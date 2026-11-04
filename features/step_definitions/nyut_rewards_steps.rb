
Given("a student has an unclaimed assignment reward") do
  @student = {
    nyut_balance: 0,
    claimed_rewards: []
  }

  @reward = {
    id: "assignment-001",
    amount: 10,
    verified: false
  }
end

Given("the assignment completion is verified") do
  @reward[:verified] = true
end

Given("the assignment completion is not verified") do
  @reward[:verified] = false
end

When("the reward is issued") do
  if @reward[:verified] &&
     !@student[:claimed_rewards].include?(@reward[:id])

    @student[:nyut_balance] += @reward[:amount]
    @student[:claimed_rewards] << @reward[:id]
  end
end

When("the student requests the reward") do
  if @reward[:verified] &&
     !@student[:claimed_rewards].include?(@reward[:id])

    @student[:nyut_balance] += @reward[:amount]
    @student[:claimed_rewards] << @reward[:id]
  end
end

Given("a student has already received a reward for an assignment") do
  @student = {
    nyut_balance: 10,
    claimed_rewards: [ "assignment-001" ]
  }

  @reward = {
    id: "assignment-001",
    amount: 10,
    verified: true
  }

  @balance_before_request = @student[:nyut_balance]
end

When("the student requests the same reward again") do
  if @reward[:verified] &&
     !@student[:claimed_rewards].include?(@reward[:id])

    @student[:nyut_balance] += @reward[:amount]
    @student[:claimed_rewards] << @reward[:id]
  end
end

Then("the student's NYUT balance should increase by the reward amount") do
  expected_balance = @reward[:amount]

  unless @student[:nyut_balance] == expected_balance
    raise "Expected balance #{expected_balance}, " \
          "got #{@student[:nyut_balance]}"
  end
end

Then("no NYUT should be issued") do
  unless @student[:nyut_balance] == 0
    raise "Expected zero NYUT, got #{@student[:nyut_balance]}"
  end
end

Then("no additional NYUT should be issued") do
  unless @student[:nyut_balance] == @balance_before_request
    raise "Duplicate reward was issued"
  end
end
