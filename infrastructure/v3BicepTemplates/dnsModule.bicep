

param dnsZoneName string = 'secure.firetrucklogistics.com'

param tags object


resource dnsZone 'Microsoft.Network/dnsZones@2023-07-01-preview' = {
  location: 'global'
  name: dnsZoneName
  properties: {
    zoneType: 'Public'
  }
  tags: tags
  
}


output dnsZoneId string = dnsZone.id

output nameServers array = dnsZone.properties.nameServers

output dnsZoneName string = dnsZone.name

