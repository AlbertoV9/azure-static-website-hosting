# Architecture Decisions

---

# Version 2 - Azure Storage Account Static Website Hosting

## 1. Context

This document describes the architectural decisions made during the second implementation of the Azure Static Website Hosting project.

The project simulates a small logistics company, Firetruck Logistics, that requires a simple, reliable, and cost-effective website to publish information about its services, pricing, and contact details.

The first version focused on hosting static website content using an Azure Storage Account.

The second version extends the architecture by introducing Azure Front Door, a custom domain, HTTPS, Infrastructure as Code (IaC), and cost management.

The main objectives of this implementation are:

- Improve website accessibility through a custom domain.
- Provide HTTPS support using managed TLS certificates.
- Introduce Azure Front Door for content delivery and caching.
- Automate infrastructure provisioning using Bicep.
- Apply appropriate storage security and data protection settings.
- Gain practical experience with DNS configuration and HTTP redirection.
- Evaluate operating costs and establish an Azure budget.
- Maintain a simple architecture suitable for a small business.

## Architecture Overview

The current implementation consists of:

Client -> Clouflare Reverse Proxy -> Azure Front Door -> Azure Storage Static Website Endpoint

Cloudflare is used as the authoritative DNS provider and manages the redirect from the root domain to the www subdomain.

The public website is accessible through:

https://www.firetrucklogistics.com

The website consists of static HTML, CSS, JavaScript.

No application backend or database is required.

---

## 2. Storage Account Architecture Decisions

## ADR-001: Website Hosting Platform

### Decision

Continue using Azure Storage Account Static Website Hosting as the website hosting platform.

### Reasoning

Azure Storage provides a simple and cost-effective solution for hosting static website content.

The main advantages are:

- Low operating costs.
- Minimal infrastructure requirements.
- No server or operating system maintenance.
- Native support for static HTML, CSS, JavaScript, and image files.
- Integration with Azure Front Door.
- Possibility of extending the Azure infrastructure as business requirements evolve.

For a small logistics company, this approach reduces infrastructure complexity and ongoing maintenance requirements.

It may also be suitable for an organization already using Azure Storage, although hosting-related storage, transaction, and networking costs still apply.

## Alternatives Considered

Azure Static Web Apps: Provides additional deployment and application features but introduces capabilities that are not currently required.

Azure App Service: Supports more complex applications and backend functionality but would introduce unnecessary infrastructure for this workload.

## Status

Implemented

## ADR-002: Azure Region Selection

### Decision

Deploy resources in Poland Central.

### Reasoning

Poland Central was selected based on the initial cost comparison and the expected geographical location of website visitors.

The main considerations were:

- Lower estimated costs compared with East US for the evaluated configuration.
- Geographical proximity to the expected European audience.
- Availability of the required regional Azure services.
- Storage of the website data within an EU region.

Azure Front Door is a global service and is not deployed within Poland Central.

### Trade-offs

Pros

- Lower projected cost
- Regional proximity to expected users

Cons

- A smaller regional service footprint compared with more established Azure regions.

### Status

Implemented

## ADR-003: Storage Workload Type

### Decision

Select Primary Workload - General Purpose V2.

### Reasoning

The Storage Account will operate as the primary hosting location for static website assets.

Specialized workload types such as analytics-oriented configurations would not align with the project requirements.

### Status

Implemented

## ADR-004: Storage Performance Tier

### Decision

Select Standard performance.

### Reasoning

The website consists of:

- HTML
- CSS
- JavaScript
- Images

Premium storage performance would increase costs without providing meaningful benefits for a static website workload.

### Alternatives Considered

- Premium

### Status

Implemented

## ADR-005: Storage Replication Strategy

### Decision

Select Zone Redundant Storage (LRS).

### Reasoning

LRS maintains multiple copies of data within a single physical datacenter in the selected Azure region.

For this small static website, the additional cost of zone-redundant replication was not considered necessary.

### Alternatives Considered

- ZRS

### Trade-offs

Pros

- Lower cost

Cons

- Lack of datacenter failure protection.

### Status

Implemented

## ADR-006: Advanced Storage Features

### Decision

Disable:

- Hierarchical Namespace
- SFTP
- NFS v3
- Cross-tenant Replication

### Reasoning

The project hosts a simple static website and does not require:

- Data Lake functionality
- file transfer workloads
- analytics workloads
- cross-tenant replication

These services would introduce unnecessary complexity.

### Status

Implemented


## ADR-007: Data Access Tier

### Decision

Select Hot tier.

### Reasoning

Website assets are expected to be accessed regularly by visitors.

Hot tier is optimized for frequently accessed content.

### Alternatives Considered

- Cool
- Archive

### Status

Implemented

## ADR-008: Data Protection Strategy

### Decision

Enable:

- Blob Soft Delete
- Container Soft Delete

Disable:

- Point-in-Time Restore
- Blob Change Feed
- Version-Level Immutability
- File Share Soft Delete

### Reasoning

Soft Delete provides a recovery mechanism for accidentally deleted blobs and containers during the configured retention period.

Advanced data protection capabilities were not considered necessary for this small static website.

Website source files are also maintained in GitHub, providing an additional mechanism for recovering and redeploying application content.

### Status

Implemented

## ADR-009: Storage Security Baseline

### Decision

Enable:

- Secure Transfer Required
- TLS 1.2

Disable:

- Blob Anonymous Access
- Microsoft Defender for Storage

### Reasoning

The Storage Account uses a basic security configuration appropriate for the workload.

Secure Transfer Required enforces encrypted connections for supported Storage service requests.

TLS 1.2 establishes the minimum supported TLS version.

Anonymous blob access is disabled to prevent unintended public access through ordinary blob containers.

However, Azure Static Website Hosting exposes website files through the public $web static website endpoint. Disabling anonymous blob access does not make this endpoint private.

Microsoft Defender for Storage was not enabled because the workload contains publicly accessible static content and the additional protection was not considered necessary for this implementation.

Azure Front Door provides HTTPS for the custom domain and forwards requests to the origin using HTTPS.

### Status

Implemented

## ADR-010: Encryption Strategy

### Decision

Use Microsoft Managed Keys (MMK).

Do not enable:

- Customer Managed Keys
- Infrastructure Encryption

### Reasoning

The workload hosts public website assets and does not currently require advanced compliance or key management controls.

Microsoft Managed Keys provide encryption at rest while minimizing operational overhead.

### Status

Implemented

## 3. Infrastructure As Code

## ADR-011: Infrastructure Deployment Using Bicep

### Decision

Use Azure Bicep to define and deploy the infrastructure.

The implementation is divided into three files:

- Main infrastructure deployment file.
- Storage Account module.
- Azure Front Door module.

### Reasoning

The first version of the project focused on understanding Azure Storage and the initial hosting configuration.

The second version introduces Infrastructure as Code to make infrastructure deployments more consistent and maintainable.

Bicep was selected because it provides:

- Native integration with Azure Resource Manager.
- Declarative resource configuration.
- Reusable modules.
- Parameterized deployments.
- Improved readability compared with raw ARM JSON templates.
- Support for incremental infrastructure updates.
- Modular Architecture

The main Bicep file coordinates infrastructure deployment.

The Storage Account module defines the hosting infrastructure and related settings.

The Azure Front Door module defines the content delivery infrastructure, including the profile, endpoint, origin group, origin, route, and custom domain.

This separation improves readability and allows individual components to be maintained more easily.

### Deployment Approach

The infrastructure uses a subscription-scope deployment.

Resource deployment is coordinated through Bicep modules.

Azure Resource Manager evaluates resource dependencies and creates or updates resources to match the declared configuration.

### Future Improvements

Introduce GitHub Actions to automate Bicep validation and infrastructure deployment.

### Status

Implemented

## 4. Azure Front Door Architecture Decisions

## ADR-012: Azure Front Door Implementation

### Decision

Use Azure Front Door Standard as the public entry point for the website.

### Reasoning

Azure Storage Static Website Hosting supports HTTPS through its native endpoint but does not provide native HTTPS support for custom domains.

Azure Front Door was introduced to provide:

HTTPS for the custom domain.
Managed TLS certificates.
Global content delivery.
Edge caching.
Routing to the Azure Storage static website origin.
HTTP-to-HTTPS redirection.

Azure Front Door also provides an opportunity to gain practical experience with CDN architecture and networking concepts.

### SKU Selection

The selected SKU is:

Standard_AzureFrontDoor

Azure Front Door Premium was considered but not selected.

Premium provides additional capabilities, including Private Link origin connectivity and enhanced security features.

These capabilities were not considered necessary for the current workload.

The website contains only public static content and does not include a backend application or database.

The additional cost of Premium was therefore not justified.

### Trade-offs

Advantages

- Managed HTTPS certificates.
- Global content delivery.
- CDN caching.
- Centralized routing configuration.
- Lower cost compared with Premium.

Limitations

- Additional recurring costs compared with direct Storage hosting.
- No Private Link origin connectivity with the selected SKU.
- Publicly accessible Storage static website origin.

### Status

Implemented

## ADR-013: Origin Group and Origin Configuration

### Decision

Configure one Azure Front Door origin group containing a single origin.

The origin points to the Azure Storage static website endpoint.

### Reasoning

The website serves a single set of static files and does not require multiple backend services.

An origin group is required to organize the origin configuration used by Azure Front Door routing.

The origin group contains one origin because the current implementation does not require geographic redundancy or load distribution across multiple backends.

### Health Probes

Health probes are configured to monitor origin availability.

However, with only one origin, health probes do not provide automatic failover to another origin.

### Load Balancing Configuration

Load balancing settings are explicitly defined in Bicep as part of the origin group configuration.

These settings are useful when multiple origins are available.

In the current implementation, there is no meaningful distribution of traffic between origins because only one origin exists.

### Certificate Name Validation

The following setting is enabled:

enforceCertificateNameCheck: true

This instructs Azure Front Door to validate the origin's TLS certificate hostname when establishing HTTPS connections.

The certificate presented by the origin must match the hostname expected by Front Door.

This helps prevent connections to an origin presenting an unexpected certificate.

### Status

Implemented

## ADR-014: Azure Front Door Routing and Caching

### Decision

Configure an Azure Front Door route to forward website requests to the Storage static website origin.

### Routing Configuration

The route uses:

- enabledState: 'Enabled'
- forwardingProtocol: 'HttpsOnly'
- httpsRedirect: 'Enabled'
- linkToDefaultDomain: 'Enabled'

Supported client protocols:

- HTTP
- HTTPS
- Reasoning

Both HTTP and HTTPS are accepted so that Azure Front Door can redirect HTTP requests to HTTPS.

The origin forwarding protocol is restricted to HTTPS to encrypt communication between Azure Front Door and Azure Storage.

### Request Flow

- A visitor requests a website resource.
- The request reaches Azure Front Door.
- Azure Front Door checks whether the requested content is available in its cache.
- If a valid cached response is available, Front Door can return it directly.
- Otherwise, Front Door forwards the request to the Azure Storage static website endpoint.
- The origin returns the requested resource.
- Front Door delivers the response to the client and may cache it according to the applicable caching rules.

### Compression

The following setting is enabled:

- isCompressionEnabled: true

Compression can reduce the amount of data transferred for eligible content types.

Although the website is relatively small, compression may improve transfer efficiency.

### Query String Caching

The following configuration is used:

- queryStringCachingBehavior: 'UseQueryString'

This means that query string values are included when distinguishing cached requests.

For example:

/style.css?v=1

and

/style.css?v=2

can be treated as separate cache entries.

This allows versioned asset URLs to request different cached content.

However, the setting does not automatically detect file modifications or invalidate existing cached content.

### Status

Implemented


## ADR-015: Custom Domain Configuration

### Decision

Configure the following custom domain in Azure Front Door:

- www.firetrucklogistics.com

### Configuration

The custom domain uses:

- Azure Front Door Managed Certificate
- Minimum TLS Version: TLS 1.2
- HTTPS
- Azure Front Door routing

### Reasoning

Using a custom domain provides a professional and recognizable website address.

The www subdomain was selected as the canonical website hostname.

Azure Front Door manages certificate provisioning and renewal, reducing the need for manual certificate management.

### Domain Validation

Domain ownership is validated using a DNS TXT record.

The validation record is configured in Cloudflare DNS.

### Status

Implemented

## ADR-016: Cloudflare DNS and Root Domain Redirection

### Decision

Use Cloudflare as the domain registrar and authoritative DNS provider.

Configure the root domain to redirect permanently to the www subdomain.

### DNS Configuration

The domain is:

 -firetrucklogistics.com

The canonical website hostname is:

- www.firetrucklogistics.com

The www DNS record points to the Azure Front Door endpoint.

The root domain is configured through Cloudflare with proxying enabled to allow the redirect rule to be processed.

### Root Domain Redirect

A Cloudflare Redirect Rule was created.

Hostname equals firetrucklogistics.com

Action:

301 Permanent Redirect

Destination:

https://www.firetrucklogistics.com

### Reasoning

The redirect ensures that visitors using the root domain are directed to the canonical website hostname.

This avoids the need to configure the root domain as a separate Azure Front Door custom domain.

The HTTP 301 status code indicates a permanent redirect.

### DNS Resolution

When a visitor requests:

https://www.firetrucklogistics.com

the DNS resolver follows the CNAME record associated with the hostname to resolve the Azure Front Door endpoint.

The browser then establishes a connection using the resolved IP address.

Azure Front Door identifies the requested custom domain and processes the request using the associated route.

### Cloudflare Security

Cloudflare provides authoritative DNS hosting and supports DNS security features such as DNSSEC.

The proxied root domain also benefits from Cloudflare's proxy-layer protections.

### Decision: 

Enable Cloudflare proxying for both the root domain and the www subdomain.

### Reasoning: 

Cloudflare proxying provides an additional security layer, including DDoS protection and available WAF capabilities, before traffic reaches Azure Front Door. The root domain is redirected to the canonical www hostname using a permanent HTTP 301 redirect.

### Trade-offs: 

Using Cloudflare and Azure Front Door together introduces additional complexity in TLS certificate management, caching, and troubleshooting. The Azure Front Door endpoint and Storage static website origin are not made private by this configuration.

## ADR-017: Azure Budgeting and Cost Evaluation

### Decision

Configure Azure budgeting and evaluate the expected monthly infrastructure costs.

### Reasoning

Cost management is particularly important for a small business with limited infrastructure requirements.

The first implementation using Azure Storage Static Website Hosting had relatively low expected operating costs.

The introduction of Azure Front Door increases the recurring infrastructure cost.

### Estimated Monthly Cost

The initial cost estimate for the second implementation is approximately:

€33 per month

Azure Front Door Standard represents the main component of the estimated recurring cost.

Actual costs may vary depending on:

- Data transfer.
- Number of requests.
- Storage consumption.
- Azure Front Door usage.
- Other billable operations.
- Budgeting

An Azure budget was configured to help monitor infrastructure spending.

Budgeting provides cost visibility and can generate alerts when configured thresholds are reached.

However, Azure budgets do not automatically stop resources or enforce a spending limit.

### Trade-offs

The additional Azure Front Door cost was accepted to gain:

- Custom domain HTTPS support.
- Managed certificates.
- CDN capabilities.
- Improved routing functionality.
- Practical experience with Azure networking and content delivery.

For a small static website, this additional cost may not always be justified in a real production environment.

### Status

Implemented


## Current architecture limitaions

The current implementation intentionally maintains a relatively simple architecture.

The following limitations have been accepted:

### Single Origin

Only one Azure Storage static website origin is configured.

No secondary origin is available for automatic failover.

### Public Storage Endpoint

The Azure Storage static website endpoint remains publicly accessible.

Visitors can potentially access the Storage website endpoint without passing through Azure Front Door.

### No Application Backend

The website does not use:

- Application servers.
- APIs.
- Databases.
- Server-side processing.
- No Azure WAF Policy

An Azure WAF policy has not been included in the current implementation.

The website serves only public static content, and additional WAF functionality was not considered necessary for the current project scope.

### Manual Website Deployment

Website files are not yet automatically deployed through a dedicated CI/CD workflow.


## Future Improvements

The following improvements are planned for future development.

### GitHub Actions: Infrastructure Validation

Create a GitHub Actions workflow to validate Bicep files before infrastructure changes are deployed.

Potential validation steps include:

- Bicep compilation.
- Bicep linting.
- Azure deployment validation.
- Azure deployment what-if analysis.
- GitHub Actions: Infrastructure Deployment

Automate Azure infrastructure deployments using GitHub Actions.

The workflow could use OpenID Connect (OIDC) authentication to Azure, avoiding long-lived client secrets.

### GitHub Actions: Website Deployment

Create a separate workflow to deploy updated website files to the Azure Storage $web container.

This would reduce manual deployment work and make website updates more consistent.

### Monitoring

Evaluate Azure Monitor and diagnostic logging to improve visibility into:

- Azure Front Door requests.
- Origin availability.
- HTTP errors.
- Storage usage.
- Security Improvements

Reevaluate the need for Azure WAF and additional origin protection if the website becomes more complex or business requirements change.

## Conclusion

The second implementation extends the original Azure Storage Static Website Hosting solution into a more complete cloud architecture.

The introduction of Azure Front Door provides managed HTTPS, custom domain support, routing, and CDN capabilities.

Bicep improves infrastructure maintainability by defining Azure resources through reusable modules.

Cloudflare provides DNS management and root domain redirection, while Azure budgeting improves visibility into operating costs.

The resulting solution meets the current requirements of the fictional logistics company while providing practical experience with Azure infrastructure, networking, security, Infrastructure as Code, and cost management.