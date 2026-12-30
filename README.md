# Azure Static Website Hosting for a Small Logistics Company

## Project Overview

This project simulates a small logistics company, Firetruck Logistics, that wants to establish an online presence by publishing information about its services, pricing, and contact details.

The goal is to design and deploy a simple cloud hosting solution that meets the following requirements:

- Cost-effective infrastructure
- Low maintenance and operational overhead
- Basic security best practices
- High availability where practical
- Ability to support future growth

The project is also an opportunity to gain hands-on experience with Azure infrastructure, networking, Infrastructure as Code (IaC), DNS, HTTPS, and cloud cost management.

## Solution

The website is hosted using Azure Blob Storage Static Website Hosting, with Azure Front Door Standard providing HTTPS, CDN caching, and routing capabilities.

A custom domain, `firetrucklogistics.com`, is registered and managed through Cloudflare.

Cloudflare manages DNS and proxies incoming traffic to Azure Front Door. A permanent HTTP 301 redirect forwards requests from the root domain to the `www` subdomain.

Azure Front Door uses a managed TLS certificate for the custom domain and forwards requests to the Azure Storage static website endpoint over HTTPS.

The infrastructure is defined using modular Bicep templates to improve deployment consistency, repeatability, and maintainability.

## Architecture

### Version 2: Current Implementation

[![Infrastructure Architecture](documentation/v2StorageAccountWebHosting/infrastructureDiagram.drawio.png)](documentation/v2StorageAccountWebHosting/infrastructureDiagram.drawio.png)

*Click the diagram to view it in full size.*

The current architecture follows this request flow:

Browser → Cloudflare Proxy → Azure Front Door → Azure Storage Static Website

- **Cloudflare:** DNS management, root domain redirection, and proxy-layer security.
- **Azure Front Door Standard:** HTTPS, managed TLS certificates, routing, and CDN caching.
- **Azure Storage Account:** Hosts the static HTML, CSS, JavaScript, and image files.
- **Bicep:** Defines and deploys Azure infrastructure through reusable modules.

Azure Front Door serves eligible content from its cache when available. Otherwise, requests are forwarded to the Storage static website origin.

### Technologies

- Azure Storage Account
- Azure Front Door Standard
- Azure Bicep
- Azure Resource Manager
- Cloudflare DNS and Proxy
- Git
- GitHub
- HTML, CSS, JavaScript

### Infrastructure as Code

The infrastructure is organized into three Bicep files:

- Main deployment file
- Storage Account module
- Azure Front Door module

The modular structure separates resource configurations and makes infrastructure changes easier to manage.

## Project Evolution

### Version 1: Initial Static Website Hosting

The first implementation focused on deploying a static website using Azure Storage Account.

**Architecture:**

Browser → Azure Storage Static Website Endpoint

**Technologies:**
- Azure Storage Account
- ARM Templates
- Git and GitHub

This version provided practical experience with Azure Storage configuration, static website hosting, security settings, and cost estimation.

### Version 2: Azure Front Door and Custom Domain

The second implementation extended the original solution by introducing:

- Azure Front Door Standard
- Custom domain configuration
- Cloudflare DNS and proxy
- HTTPS with managed TLS certificates
- CDN caching and routing
- Modular Bicep infrastructure
- Azure budgeting and cost evaluation

The estimated infrastructure cost is approximately €33 per month, with Azure Front Door representing the main recurring expense. Actual costs depend on usage.

## Documentation

Detailed technical decisions and configuration information are available in the documentation directory:

- documentation/v1StorageAccountWebHosting/v1ArchitectureDecisions.md
- documentation/v2StorageAccountWebHosting/v2ArchitectureDecisions.md
- documentation/projectJournal.md

## Future Improvements

- Implement GitHub Actions for Bicep validation and infrastructure deployment.
- Automate website deployment to Azure Storage.
- Improve monitoring and diagnostic logging.
- Evaluate additional security capabilities, including Azure WAF, if required.

## Project Status

**Version 2 deployed and operational.**

The website is accessible through its custom domain using HTTPS.

Infrastructure deployment is managed using Bicep, while CI/CD automation remains a planned improvement.
