class MembershipsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to manage your membership.") }

  # GET /membership
  def show
  end
end
