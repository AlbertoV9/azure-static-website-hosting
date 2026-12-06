

targetScope = 'subscription'

param location string = 'polandcentral'
param rgName string = 'staticwebsitehosting'







resource newRG 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  location: location
  name: rgName
}


module newStorageAccount 'storageAccountModule.bicep' = {
  scope: newRG
  name: 'storageAccountDeploy'
  params: {
    location: location
  }
}
