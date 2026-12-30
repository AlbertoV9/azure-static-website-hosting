
param location string

param storageAccountName string = 'staticweb${uniqueString(resourceGroup().id)}'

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
