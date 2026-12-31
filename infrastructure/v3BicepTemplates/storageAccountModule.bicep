
param location string

param storageAccountName string = 'statweb${uniqueString(resourceGroup().id)}sec'

param tags object


resource storageAccount 'Microsoft.Storage/storageAccounts@2026-09-01' = {
  location: location
  name: storageAccountName
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    publicNetworkAccess: 'Enabled'
  }
  tags: tags
}

resource blobStaticWebAppDeploy 'Microsoft.Storage/storageAccounts/blobServices@2026-09-01' = {
  name: 'default'
  parent: storageAccount
  properties: {
    staticWebsite: {
      enabled: true
      indexDocument: 'index.html'
      errorDocument404Path: '404.html'
    }
  }
}


output storageAccountEndpoint string = storageAccount.properties.primaryEndpoints.web
output storageAccountId string = storageAccount.id
