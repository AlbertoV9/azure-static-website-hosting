
param location string
param storageAccountName string = 'static-web-hosting-${uniqueString(resourceGroup().id)}'



resource newStorageAccount 'Microsoft.Storage/storageAccounts@2026-09-01' = {
  location: location
  name: storageAccountName
  sku: {
    name: 'Standard_ZRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
  }

}
