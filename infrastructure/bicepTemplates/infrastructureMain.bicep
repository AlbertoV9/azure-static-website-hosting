

targetScope = 'subscription'

param location string = 'polandcentral'
param rgName string = 'staticwebsitehosting'

var tag = {
  project: 'blobWebHosting'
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
  }

}

