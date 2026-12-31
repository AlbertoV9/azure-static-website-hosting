

targetScope = 'subscription'

param location string = 'polandcentral'
param rgName string = 'staticwebsitehostingsec'

var tag = {
  project: 'blobWebHostingSecure'
}






resource newRG 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  location: location
  name: rgName
  tags: tag
}


module storageAccount 'storageAccountModule.bicep' = {
  scope: newRG
  name: 'storageAccountDeploy'
  params: {
    location: location
    tags: tag
  }
}


module azureFrontDoor 'azureFrontDoorModule.bicep' = {
  scope: newRG
  name: 'azFD'
  params: {
    storageAccountEndpoint: storageAccount.outputs.storageAccountEndpoint
    tags: tag
    storageAccountId: storageAccount.outputs.storageAccountId
    wafPolicyId: waf.outputs.wafPolicyId
    azureDNSId: dnsZone.outputs.dnsZoneId
  }

}


module waf 'wafModule.bicep' = {
  scope: newRG
  name: 'waf'
  params: {
    tags: tag
  }
}


module dnsZone 'dnsModule.bicep' = {
  scope: newRG
  name: 'dnsZone'
  params: {
    tags: tag
  }
}

module dnsRecords 'dnsRecordsModule.bicep' = {
  scope: newRG
  name: 'dnsRecords'
  params: {
    dnsZoneName: dnsZone.outputs.dnsZoneName
    cnameRecord: azureFrontDoor.outputs.afdEndpoint
    afdEndpointId: azureFrontDoor.outputs.afdEndpointId
  }
}
