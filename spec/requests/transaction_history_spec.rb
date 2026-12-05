require "rails_helper"

RSpec.describe "Transaction history", type: :request do
  let(:user) { User.create!(name: "Jayant Katiyar", email: "jk7425@nyu.edu", password: "password123") }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "sends the visitor to the sign in page" do
      get wallet_transactions_path

      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("Please sign in to view your transaction history.")
    end
  end

  context "when signed in" do
    let!(:wallet) { Wallet.create!(user: user, balance: 600) }

    before { sign_in(user) }

    def add_entry(target_wallet, description, amount, type, at)
      target_wallet.ledger_entries.create!(description: description, amount: amount, entry_type: type, created_at: at)
    end

    it "lists every entry newest first with the date and a signed amount" do
      add_entry(wallet, "Event: HackNYU check-in", 50, "event_credit", Time.zone.local(2026, 10, 20, 12))
      add_entry(wallet, "Received from Fiona Free", 30, "transfer_in", Time.zone.local(2026, 10, 25, 12))

      get wallet_transactions_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Oct 20, 2026", "+50", "+30")
      expect(response.body.index("Received from Fiona Free")).to be < response.body.index("Event: HackNYU check-in")
    end

    it "does not show another student's entries" do
      other = User.create!(email: "as23662@nyu.edu", password: "password123")
      add_entry(Wallet.create!(user: other), "Event: Career Fair", 25, "event_credit", 1.day.ago)

      get wallet_transactions_path

      expect(response.body).not_to include("Event: Career Fair")
    end

    it "says so when the student has no entries" do
      get wallet_transactions_path

      expect(response.body).to include("No transactions yet.")
    end

    context "with a type filter" do
      before do
        add_entry(wallet, "Sent to Abhigam Shah", -20, "transfer_out", 2.days.ago)
        add_entry(wallet, "Received from Fiona Free", 30, "transfer_in", 1.day.ago)
      end

      it "shows only sent credits when filtering by Sent" do
        get wallet_transactions_path, params: { type: "sent" }

        expect(response.body).to include("Sent to Abhigam Shah")
        expect(response.body).not_to include("Received from Fiona Free")
      end

      it "keeps the chosen filter selected" do
        get wallet_transactions_path, params: { type: "received" }

        expect(response.body).to match(%r{<a aria-current="true"[^>]*href="#{Regexp.escape(wallet_transactions_path(type: "received"))}">Received</a>})
      end

      it "says so when nothing matches the filter" do
        get wallet_transactions_path, params: { type: "event_credit" }

        expect(response.body).to include("No transactions match this filter.")
        expect(response.body).not_to include("No transactions yet.")
      end
    end

    context "with more than one page of entries" do
      def add_entries(count, type: "event_credit")
        count.times { |i| add_entry(wallet, "Entry #{i + 1}", 10, type, (count - i).hours.ago) }
      end

      def row_count
        response.body.scan('<tr class="ledger-entry"').size
      end

      it "shows 25 entries on the first page and links to the next page" do
        add_entries(30)

        get wallet_transactions_path

        expect(row_count).to eq(25)
        expect(response.body).to include(">Next</a>")
        expect(response.body).not_to include(">Previous</a>")
      end

      it "shows the rest on the second page with a link back" do
        add_entries(30)

        get wallet_transactions_path, params: { page: 2 }

        expect(row_count).to eq(5)
        expect(response.body).to include(">Previous</a>")
        expect(response.body).not_to include(">Next</a>")
      end

      it "does not link to a next page when exactly 25 entries fit" do
        add_entries(25)

        get wallet_transactions_path

        expect(row_count).to eq(25)
        expect(response.body).not_to include(">Next</a>")
      end

      it "keeps the filter in the page links" do
        add_entries(30, type: "transfer_in")

        get wallet_transactions_path, params: { type: "received" }

        expect(response.body).to include(CGI.escapeHTML(wallet_transactions_path(type: "received", page: 2)))
      end

      it "falls back to the first page for a page number that is not valid" do
        add_entries(30)

        get wallet_transactions_path, params: { page: "abc" }

        expect(row_count).to eq(25)
      end
    end
  end
end
