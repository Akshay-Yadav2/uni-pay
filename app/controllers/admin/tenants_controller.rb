module Admin
  class TenantsController < ApplicationController
    include AdminOnly

    def index
      @tenants = Tenant.order(:name)
    end

    def new
      @tenant = Tenant.new
    end

    def create
      @tenant = Tenant.new(tenant_params)

      if @tenant.save
        redirect_to admin_tenants_path, notice: "Tenant was successfully created."
      else
        render :new, status: :unprocessable_content
      end
    end

    private

    def tenant_params
      params.require(:tenant).permit(:name)
    end
  end
end
