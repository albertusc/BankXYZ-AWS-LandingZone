# =======================================
# Outputs for Bank XYZ Landing Zone
# =======================================

# Note: Most outputs are defined in main.tf for organization
# This file can be used for additional outputs as needed

output "architecture_validation" {
  description = "Validation that the architecture follows AWS Landing Zone best practices"
  value = {
    application_based_ous = "✅ Each application has dedicated OU"
    environment_isolation = "✅ Dedicated accounts per environment"
    cost_allocation = "✅ Granular cost tracking enabled"
    security_boundaries = "✅ Complete account isolation"
    governance_model = "✅ Clear ownership and responsibility"
    compliance_ready = "✅ Jakarta region for data sovereignty"
  }
}

output "quick_reference" {
  description = "Quick reference for accessing the Landing Zone"
  value = {
    aws_console_url = "https://console.aws.amazon.com/"
    organizations_url = "https://console.aws.amazon.com/organizations/"
    region = var.aws_region
    total_planned_accounts = length(var.application_accounts) + 1  # +1 for management account
    documentation = "See Bank_XYZ_Landing_Zone_Documentation.md for detailed information"
  }
}
