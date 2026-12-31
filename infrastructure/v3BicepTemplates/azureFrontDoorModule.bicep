
param frontDoorProfileName string = 'azFrontDoorSec'

param afdEndpointName string = 'azfEndpointSec'

param frontDoorOriginGroupName string = 'afdOriginGroupSec'

param afdOriginName string = 'afdOriginSec'

param storageAccountEndpoint string

param storageAccountId string

param afdRouteName string = 'afdRouteSec'

param customDomainName string = 'customDomainSec'

param privateLinkLocation string = 'germanywestcentral'

param secPolicyName string = 'secPolicy'

param wafPolicyId string

param azureDNSId string

param apexRedirectRuleSetName string = 'apexRedirectRuleSet'

param tags object

var storageHostName = (replace(replace(storageAccountEndpoint, 'https://', ''), '/', ''))


resource frontDoorProfile 'Microsoft.Cdn/profiles@2026-10-01' = {
  name: frontDoorProfileName
  location: 'global'
  sku: { name: 'Premium_AzureFrontDoor' }
  tags: tags
}


resource afdEndpoint 'Microsoft.Cdn/profiles/afdEndpoints@2026-10-01' = {
  name: afdEndpointName
  location: 'global'
  parent: frontDoorProfile
  properties: {
    enabledState: 'Enabled'
  }
  tags: tags
}

output afdEndpoint string = afdEndpoint.properties.hostName
output afdEndpointId string = afdEndpoint.id


resource originGroup 'Microsoft.Cdn/profiles/originGroups@2026-10-01' = {
  name: frontDoorOriginGroupName
  parent: frontDoorProfile
  properties: {
    healthProbeSettings: {
      probePath: '/index.html'
      probeProtocol: 'Https'
      probeRequestType: 'HEAD'
      probeIntervalInSeconds: 120
    }
    loadBalancingSettings: {
      additionalLatencyInMilliseconds: 50
      sampleSize: 4
      successfulSamplesRequired: 3
    }
  }
}


resource afdOrigin 'Microsoft.Cdn/profiles/originGroups/origins@2026-10-01' = {
  parent: originGroup
  name: afdOriginName
  properties: {
    enabledState: 'Enabled'
    enforceCertificateNameCheck: true
    hostName: storageHostName
    httpsPort: 443
    originHostHeader: storageHostName
    sharedPrivateLinkResource: {
      privateLink: {
        id: storageAccountId
      }
      groupId: 'web'
      privateLinkLocation: privateLinkLocation
      requestMessage: 'Private Link connection for Firetruck Logistics V3'
    }
  }
}


resource afdRoute 'Microsoft.Cdn/profiles/afdEndpoints/routes@2026-10-01' = {
  parent: afdEndpoint
  name: afdRouteName
  dependsOn: [
    afdOrigin
  ]
  properties: {
    cacheConfiguration: {
      compressionSettings: {
        contentTypesToCompress: [
          'text/html'
          'text/css'
          'application/javascript'
        ]
        isCompressionEnabled: true
      }
      queryStringCachingBehavior: 'UseQueryString'
    }
    customDomains: [
      {
        id: customDomain.id
      }
      {
        id: apexCustomDomain.id
      }
    ]
    enabledState: 'Enabled'
    forwardingProtocol: 'HttpsOnly'
    httpsRedirect: 'Enabled'
    linkToDefaultDomain: 'Disabled'
    originGroup: {
      id: originGroup.id
    }
    patternsToMatch: [
      '/*'
    ]
    supportedProtocols: [
      'Https'
      'Http'
    ]
    ruleSets: [
      {
        id: apexRedirectRuleSet.id
      }
    ]
  }
}


resource customDomain 'Microsoft.Cdn/profiles/customDomains@2026-10-01' = {
  parent: frontDoorProfile
  name: customDomainName
  properties: {
    hostName: 'www.secure.firetrucklogistics.com'
    tlsSettings: {
      certificateType: 'ManagedCertificate'
      minimumTlsVersion: 'TLS12'
    }
    azureDnsZone: {
      id: azureDNSId
    }
  }
}

resource apexCustomDomain 'Microsoft.Cdn/profiles/customDomains@2026-10-01' = {
  parent: frontDoorProfile
  name: 'apexCustomDomainSec'
  properties: {
    hostName: 'secure.firetrucklogistics.com'
    azureDnsZone: {
      id: azureDNSId
    }
    tlsSettings: {
      certificateType: 'ManagedCertificate'
      minimumTlsVersion: 'TLS12'
    }
  }
}


resource secPolicy 'Microsoft.Cdn/profiles/securityPolicies@2026-10-01' = {
  parent: frontDoorProfile
  name: secPolicyName
  properties: {
    parameters: {
      type: 'WebApplicationFirewall'
      associations: [
        {
          domains: [
            {
              id: customDomain.id
            }
            {
              id: apexCustomDomain.id
            }
          ]
          patternsToMatch: [
            '/*'
          ]
        }
      ]
      wafPolicy: {
        id: wafPolicyId
      }
    }
        }
}



resource apexRedirectRuleSet 'Microsoft.Cdn/profiles/ruleSets@2026-10-01' = {
  parent: frontDoorProfile
  name: apexRedirectRuleSetName
  properties: {
    batchMode: false
    rules: [
      {
        actions: [
                    {
            name: 'UrlRedirect'
            parameters: {
              customHostname: 'www.secure.firetrucklogistics.com'
              destinationProtocol: 'Https'
              redirectType: 'Moved'
              typeName: 'DeliveryRuleUrlRedirectActionParameters'
            }
          }
        ]
        conditions: [
                      {
              name: 'HostName'
              parameters: {
                matchValues: [
                  'secure.firetrucklogistics.com'
                ]
                negateCondition: false
                operator: 'Equal'
                typeName: 'DeliveryRuleHostNameConditionParameters'
              }
            }
        ]
        ruleName: 'apexRedirectRule'
        order: 1
        matchProcessingBehavior: 'Stop'
      }
    ]
  }
}
