

param wafPolicyName string = 'wafPolicy'


param tags object




resource wafPolicy 'Microsoft.Network/FrontDoorWebApplicationFirewallPolicies@2026-04-01' = {
  location: 'global'
  name: wafPolicyName
  properties: {
    managedRules: {
      managedRuleSets: [
        {
          ruleSetType: 'Microsoft_DefaultRuleSet'
          ruleSetVersion: '2.2'
          ruleSetAction: 'Block'
        }
      ]
    }
    policySettings: {
      enabledState: 'Enabled'
      mode: 'Detection'
    }
  }
  sku: {
    name: 'Premium_AzureFrontDoor'
  }
  tags: tags
}

output wafPolicyId string = wafPolicy.id
