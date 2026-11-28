# Azure static website hosting for a small logistics company scenario 

A small logistics company wants to increase it's online presence by publishing information about provided services, prices, contact and company details. 
The solution should be:
- economic 
- low maintanence
- follow basic security best practices 
- highly available 
- support future growth 

# Solution

In this project I deploy a static website on Azure blob Storage. I configure a custom domain in Azure DNS, secure it with HTTPS, protect it through Azure Front Door and Azure WAF, and automate deployments with Github Actions.

## Version 1 - use of the storage account as the hosting service

### Architecture
 User -> Azure Storage Account -> Static Website Hosting

 ### Technologies 
 - Azure Storage Account
 - ARM Templates
 - Git
 - Github

## Roadmap
- Statis Website Hosting
- Azure Static Web Apps
- Custom Domain
- Azure Front Door
- Azure WAF
- GitHub Actions
