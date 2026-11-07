module Admin
  class SystemParametersController < ApplicationController
    include AdminOnly

    def edit
      @parameters = parameter_values
    end

    def update
      values = parameter_params.to_h
      parameters = values.map do |key, value|
        SystemParameter.new(key: key, value: value)
      end

      if parameters.all?(&:valid?)
        SystemParameter.transaction do
          parameters.each { |parameter| SystemParameter.upsert({ key: parameter.key, value: parameter.value, updated_at: Time.current }, unique_by: :key) }
          AuditLog.create!(user: current_user, event: "system_parameters.updated", ip_address: request.remote_ip,
                           audited_changes: values)
        end
        redirect_to edit_admin_system_parameters_path, notice: "System parameters were successfully updated."
      else
        @parameters = parameter_values.merge(values)
        @errors = parameters.flat_map { |parameter| parameter.errors.full_messages }
        render :edit, status: :unprocessable_content
      end
    end

    private

    def parameter_values
      {
        "free_daily_transfer_limit" => SystemParameter.daily_limit_for("free"),
        "vip_daily_transfer_limit" => SystemParameter.daily_limit_for("vip")
      }
    end

    def parameter_params
      params.require(:system_parameters).permit(:free_daily_transfer_limit, :vip_daily_transfer_limit)
    end
  end
end
