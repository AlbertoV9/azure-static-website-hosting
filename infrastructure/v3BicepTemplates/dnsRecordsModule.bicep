
param cnamesName string = 'www'

param dnsZoneName string

param cnameRecord string 

param afdEndpointId string

resource dnsZone 'Microsoft.Network/dnsZones@2023-07-01-preview' existing = {
  name: dnsZoneName
}

resource cnames 'Microsoft.Network/dnsZones/CNAME@2023-07-01-preview' = {
  parent: dnsZone
  name: cnamesName
  properties: {
    CNAMERecord: {
      cname: cnameRecord
    }
    TTL: 300
  }
}

resource anames 'Microsoft.Network/dnsZones/A@2023-07-01-preview' = {
  name: '@'
  parent: dnsZone
  properties: {
    TTL: 300
    targetResource: {
      id: afdEndpointId
    }
  }
}
