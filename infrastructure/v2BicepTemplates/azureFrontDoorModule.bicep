
param frontDoorProfileName string = 'azFrontDoor'

param afdEndpointName string = 'azfEndpoint'

param frontDoorOriginGroupName string = 'afdOriginGroup'

param afdOriginName string = 'afdOrigin'

param storageAccountEndpoint string

param afdRouteName string = 'afdRoute'

param customDomainName string = 'customDomain'

param tags object

var storageHostName = replace(replace(storageAccountEndpoint, 'https://', ''), '/', '')


resource frontDoorProfile 'Microsoft.Cdn/profiles@2026-10-01' = {
  name: frontDoorProfileName
  location: 'global'
  sku: { name: 'Standard_AzureFrontDoor' }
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
  }
}


resource afdRoute 'Microsoft.Cdn/profiles/afdEndpoints/routes@2026-10-01' = {
  parent: afdEndpoint
  name: afdRouteName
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
    ]
    enabledState: 'Enabled'
    forwardingProtocol: 'HttpsOnly'
    httpsRedirect: 'Enabled'
    linkToDefaultDomain: 'Enabled'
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
  }
}


resource customDomain 'Microsoft.Cdn/profiles/customDomains@2026-10-01' = {
  parent: frontDoorProfile
  name: customDomainName
  properties: {
    hostName: 'www.firetrucklogistics.com'
    tlsSettings: {
      certificateType: 'ManagedCertificate'
      minimumTlsVersion: 'TLS12'
    }
  }
}
