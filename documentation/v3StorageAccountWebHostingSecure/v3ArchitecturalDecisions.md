# Architecture Decisions

## Version 3: Secure Azure Static Website Hosting

### 1. Context

Following the successful deployment of Version 2, Firetruck Logistics introduced additional security and infrastructure requirements.

Version 2 provided a working static website hosted on Azure Storage and delivered through Azure Front Door Standard, with a custom domain, managed HTTPS certificates, and Infrastructure as Code.

However, the storage origin remained publicly accessible, meaning that requests could potentially bypass Azure Front Door and reach the website directly.

Version 3 focuses on addressing this limitation while introducing additional security controls and more advanced networking concepts.

The main objectives are:

- Prevent direct public access to the Azure Storage origin.
- Introduce Azure Front Door Premium with Private Link connectivity.
- Protect incoming requests using a Web Application Firewall (WAF).
- Use Azure DNS to manage a delegated subdomain.
- Implement hostname redirection using Azure Front Door Rules Engine.
- Maintain repeatable infrastructure deployments using Bicep.
- Evaluate the cost implications of introducing additional security services.

The project continues to simulate a small logistics company requiring a reliable informational website.

The website consists of static HTML, CSS, JavaScript without an application backend or database.

### Architecture Overview

The V3 architecture introduces the following components:

- **Azure Storage Account:** Hosts the static website content.
- **Azure Front Door Premium:** Provides the public entry point, HTTPS, caching, routing, and Private Link connectivity.
- **Azure Web Application Firewall:** Inspects incoming traffic according to configured security rules.
- **Azure DNS:** Provides authoritative DNS hosting for the delegated `secure.firetrucklogistics.com` zone.
- **Azure Bicep:** Defines and deploys the infrastructure.
- **Azure Cost Management:** Provides budget monitoring and cost visibility.

The intended request flow is:

1. A visitor requests `www.secure.firetrucklogistics.com`.
2. Azure DNS resolves the hostname to the Azure Front Door endpoint.
3. Azure Front Door receives the HTTPS request.
4. The associated WAF policy evaluates the request.
5. Azure Front Door checks whether the requested content is available in its cache.
6. If necessary, Front Door connects to the Azure Storage origin through Private Link.
7. The response is delivered to the visitor.

The canonical website hostname is `https://www.secure.firetrucklogistics.com`.

The zone apex, `secure.firetrucklogistics.com`, is intended to redirect visitors to the canonical hostname.

---

# 2. Storage Architecture Decisions

## ADR-001: Continue Using Azure Storage Static Website Hosting

### Decision

Retain Azure Storage Static Website Hosting as the website hosting platform.

### Reasoning

The existing hosting solution meets the application's functional requirements. The website does not require server-side processing, databases, or application servers.

Azure Storage offers:

- Low storage and maintenance costs.
- Native static website hosting.
- Integration with Azure Front Door.
- Minimal operational complexity.
- Compatibility with the existing deployment architecture.

Changing the hosting platform would introduce unnecessary complexity without addressing the main security requirement. Instead, Version 3 focuses on securing access to the existing hosting platform.

### Status

Implemented.

---

## ADR-002: Storage Region and Configuration

### Decision

Continue deploying the Storage Account in Poland Central.

Retain the following configuration:

- Account type: StorageV2
- Performance: Standard
- Replication: LRS
- Access tier: Hot
- Secure transfer required: Enabled
- Minimum TLS version: TLS 1.2
- Anonymous blob access: Disabled

### Reasoning

The storage configuration remains appropriate for a small static website.

LRS was selected to minimize costs, accepting the absence of zone level redundancy. The Hot access tier is suitable for website assets that may be accessed frequently. Poland Central provides regional proximity to the expected European audience.

### Trade-offs

The architecture uses a single regional storage origin. Consequently, it does not provide automatic failover to another Azure region.

### Status

Implemented.

---

## ADR-003: Restricting Public Access to Azure Storage

### Decision

Use Azure Front Door Premium with Private Link to access the Azure Storage static website origin. Disable public network access to the Storage Account after uploading the website files.

### Reasoning

In Version 2, the Storage Account remained publicly accessible. Although Azure Front Door provided HTTPS and content delivery, visitors could potentially bypass Front Door by requesting the storage static website endpoint directly.

This reduced the effectiveness of enforcing security controls exclusively at the Front Door layer.

Version 3 introduces Private Link connectivity between Azure Front Door Premium and the Storage Account. The objective is to ensure that website content is accessible through the approved Front Door entry point rather than directly through the public storage endpoint.

### Implementation

The Azure Front Door origin configuration includes:

```bicep
sharedPrivateLinkResource: {
  privateLink: {
    id: storageAccountId
  }
  groupId: 'web'
  privateLinkLocation: 'germanywestcentral'
  requestMessage: 'Private Link connection for Firetruck Logistics V3'
}
```

The `web` group identifies the Storage Account static website service. Germany West Central was selected as the Private Link location. The Storage Account remains deployed in Poland Central.

### Implementation Challenge

The initial deployment required additional configuration to establish the Private Link connection. A Private Endpoint connection approval was necessary before Front Door could successfully access the origin.

Another challenge involved deploying website files while public network access was disabled.

The current implementation therefore follows this sequence:

1. Deploy the Storage Account with public network access temporarily enabled.
2. Upload the static website files.
3. Establish and approve the Private Link connection.
4. Verify that Front Door can retrieve website content.
5. Disable public network access to the Storage Account.

### Lessons Learned

Both Private Link private connection and Storage public netowork access control are required to achieve the intended origin isolation. Additionally, infrastructure deployment and application content deployment are separate processes.

### Current Limitation

The Bicep configuration still contains:

```bicep
publicNetworkAccess: 'Enabled'
```

Public access is disabled manually after website deployment. This creates a configuration difference between the intended final state and the infrastructure definition.

A future improvement will automate website deployment and enforce the required storage network configuration.

### Status

Partially automated. Private Link implemented; storage public access restriction requires a manual step.

---

# 3. Azure Front Door Architecture Decisions

## ADR-004: Upgrade to Azure Front Door Premium

### Decision

Upgrade Azure Front Door from Standard to Premium.

Selected SKU:

```bicep
sku: {
  name: 'Premium_AzureFrontDoor'
}
```

### Reasoning

Azure Front Door Standard provided sufficient functionality for Version 2, including:

- HTTPS support for the custom domain.
- Managed TLS certificates.
- Global content delivery.
- Caching.
- Request routing.

However, the V3 security requirements introduced capabilities requiring Premium. The primary reasons for upgrading were:

1. Private Link connectivity to the Storage origin.
2. Advanced WAF capabilities, including managed rule sets.
3. Centralized security controls at the public entry point.

### Trade-offs

The Premium SKU introduces significantly higher recurring costs. For a small informational website, the additional cost may not be justified solely by business requirements.

However, the upgrade was accepted as part of the project's security focused learning objectives.

### Status

Implemented.

---

## ADR-005: Origin Group and Private Origin Configuration

### Decision

Continue using a single Azure Front Door origin group containing one Azure Storage static website origin. Configure the origin to use Private Link.

### Reasoning

The website uses a single backend and does not require traffic distribution across multiple origins.

The origin group organizes the backend configuration and provides health monitoring and load balancing settings.

The origin is configured with:

- HTTPS port 443.
- Origin hostname corresponding to the Storage static website endpoint.
- Certificate name validation enabled.
- Private Link connectivity.
- The Storage Account resource ID.

### Health Probes

Health probes are configured using:

- Path: `/index.html`
- Protocol: HTTPS
- Method: HEAD
- Interval: 120 seconds

Health probes help monitor origin availability. However, because only one origin exists, automatic failover to another backend is not available.

### Lessons Learned

An Azure Front Door origin represents the backend service receiving forwarded requests. An origin group organizes one or more origins. A route connects incoming requests to the appropriate origin group.

### Status

Implemented.

---

## ADR-006: Web Application Firewall

### Decision

Introduce an Azure Web Application Firewall policy using managed security rules.

### Reasoning

Version 2 did not include the same level of application layer traffic inspection. Version 3 introduces WAF to provide protection against common web attacks and suspicious HTTP requests.

The selected configuration includes:

```bicep
managedRuleSets: [
  {
    ruleSetType: 'Microsoft_DefaultRuleSet'
    ruleSetVersion: '2.2'
    ruleSetAction: 'Block'
  }
]
```

The policy is configured with:

```bicep
policySettings: {
  enabledState: 'Enabled'
  mode: 'Detection'
}
```

### Why Detection Mode?

Detection mode allows the WAF to evaluate requests and record rule matches without actively blocking requests. This provides an opportunity to observe potential false positives before enabling enforcement.

Although the managed rule set specifies `Block`, the policy level Detection mode means matching requests are not blocked by that setting.

### Implementation

The WAF policy is deployed through a dedicated Bicep module. Its resource ID is passed to the Azure Front Door module.

A Front Door security policy associates the WAF policy with the configured custom domain.

### Lessons Learned

Creating a WAF policy does not automatically protect every Front Door hostname. The policy must be associated with the relevant domains through a Front Door security policy.

Additionally, Detection and Prevention modes serve different purposes:

- Detection monitors and logs matching traffic.
- Prevention actively enforces configured blocking actions.

### Future Improvement

Review WAF logs, investigate false positives, and transition to Prevention mode when appropriate.

### Status

Implemented in Detection mode.

---

# 4. DNS and Custom Domain Architecture Decisions

## ADR-007: Introduce Azure DNS

### Decision

Use Azure DNS as the authoritative DNS provider for `secure.firetrucklogistics.com`.

Keep Cloudflare responsible for the parent domain `firetrucklogistics.com`.

### Reasoning

Version 2 used Cloudflare DNS for the website domain. Version 3 introduces Azure DNS to gain practical experience with:

- DNS zones.
- DNS delegation.
- Authoritative name servers.
- CNAME records.
- Alias A records.
- DNS integration with Azure Front Door.

Rather than migrating the entire domain from Cloudflare, a delegated subdomain was selected. This allows the existing V2 configuration to remain independent.

### Implementation

An Azure DNS zone was created for `secure.firetrucklogistics.com`.

The parent DNS provider delegates authority for this subdomain to Azure DNS using NS records. Azure DNS then manages records within the delegated zone.

### Lessons Learned

Registering a domain and hosting its authoritative DNS records are separate responsibilities.

Cloudflare remains the registrar and DNS provider for the parent domain. Azure DNS becomes authoritative only for the delegated subdomain.

This provides a practical example of DNS delegation without requiring a complete DNS migration.

### Status

Implemented.

---

## ADR-008: DNS Records and Azure Front Door Integration

### Decision

Create two DNS records:

**CNAME record**

- Hostname: `www.secure.firetrucklogistics.com`
- Target: Azure Front Door endpoint hostname.

**Alias A record**

- Hostname: `secure.firetrucklogistics.com`
- Target: Azure Front Door endpoint resource.

### Reasoning

The `www` hostname is a subdomain within the Azure DNS zone. It can use a CNAME record to reference the Front Door endpoint hostname.

However, `secure.firetrucklogistics.com` is the apex of the delegated DNS zone.

A conventional CNAME record cannot be used at the zone apex because it would conflict with mandatory DNS records such as SOA and NS.

Azure DNS supports alias A records referencing compatible Azure resources, including Azure Front Door endpoints.

### Implementation

The CNAME record uses the Front Door endpoint hostname:

```bicep
CNAMERecord: {
  cname: cnameRecord
}
```

The alias A record uses the Front Door endpoint resource ID:

```bicep
targetResource: {
  id: afdEndpointId
}
```

### Lessons Learned

An alias A record makes the zone apex resolvable, but it does not instruct a browser to navigate to another hostname.

HTTP redirection must be implemented by a service capable of processing HTTP requests, such as Azure Front Door.

### Status

Implemented.

---

## ADR-009: Canonical Hostname and Apex Redirection

### Decision

Use `www.secure.firetrucklogistics.com` as the canonical website hostname.

Configure `secure.firetrucklogistics.com` to redirect permanently to the canonical hostname.

### Reasoning

Visitors may attempt to access the website using either hostname. Both should lead to the same website.

Rather than maintaining two independently served website addresses, the architecture uses one canonical hostname.

### Implementation

Two Azure Front Door custom domains are configured:

- `www.secure.firetrucklogistics.com`
- `secure.firetrucklogistics.com`

Both are associated with the Front Door routing configuration.

A Front Door Rule Set contains a hostname based redirect rule.

**Condition:**

```bicep
name: 'HostName'
```

The requested hostname must match `secure.firetrucklogistics.com`.

**Action:**

```bicep
name: 'UrlRedirect'
```

The destination hostname is `www.secure.firetrucklogistics.com`.

The redirect type is `Moved`, corresponding to HTTP 301 Permanent Redirect.

### Implementation Challenge

Important discovery was that the apex hostname requires its own Front Door custom domain configuration and valid HTTPS certificate, even when its only purpose is redirection.

The browser must establish a secure HTTPS connection before receiving the redirect response.

### Lessons Learned

The components have distinct responsibilities:

- **DNS:** Resolves the requested hostname.
- **Custom Domain:** Allows Front Door to recognize and serve requests for that hostname.
- **TLS Certificate:** Enables HTTPS connections for the hostname.
- **Route:** Associates incoming requests with Front Door routing configuration.
- **Rule Set:** Defines request processing conditions and actions.
- **Redirect Rule:** Returns an HTTP redirect response to the browser.

The Rule Set must be associated with a route to participate in request processing.

### Status

Configuration implemented.

---

# 5. Infrastructure as Code

## ADR-010: Modular Bicep Architecture

### Decision

Continue using Azure Bicep for infrastructure provisioning. Extend the modular structure introduced in Version 2.

### Implementation

The deployment consists of six Bicep files:

1. `main.bicep`
2. `storageAccountModule.bicep`
3. `azureFrontDoorModule.bicep`
4. `wafModule.bicep`
5. `dnsModule.bicep`
6. `dnsRecordsModule.bicep`

### Module Responsibilities

**Main module:** Coordinates the subscription scope deployment and creates the resource group.

**Storage module:** Deploys the Storage Account and enables static website hosting.

**Azure Front Door module:** Deploys the Premium profile, endpoint, origin group, Private Link enabled origin, routes, custom domains, security policy, and redirect Rule Set.

**WAF module:** Creates the WAF policy and managed rule configuration.

**DNS module:** Creates the authoritative Azure DNS zone.

**DNS records module:** Creates the CNAME and alias A records.

### Implementation Challenge: Module Dependencies

The original design placed DNS zone creation and DNS records in the same module.

However, the DNS records required outputs from Azure Front Door. At the same time, the Front Door custom domain configuration required the Azure DNS zone resource ID.

Keeping these resources together introduced a circular dependency between modules.

### Resolution

DNS zone creation and DNS record creation were separated into independent modules.

The resulting dependency structure allows:

1. Azure DNS zone creation.
2. Front Door configuration using the DNS zone resource ID.
3. DNS record creation using Front Door endpoint outputs.

This removes the module level circular dependency.

### Lessons Learned

Bicep modules are not only useful for organizing code. Their boundaries also influence how Azure Resource Manager evaluates resource dependencies.

Separating resources according to their dependencies can simplify deployment and avoid circular references.

### Status

Implemented.

---

## ADR-011: Incremental Infrastructure Deployment

### Decision

Use Bicep to update existing infrastructure rather than manually recreating resources.

### Reasoning

During V3 development, several resources and configurations were added after the initial deployment:

- WAF policy.
- Front Door security policy.
- Private Link configuration.
- Additional custom domain.
- DNS alias record.
- Redirect Rule Set.

Bicep allows infrastructure definitions to evolve through repeated deployments.

### Implementation Challenges

Several deployment attempts encountered resource validation and dependency errors.

The troubleshooting process involved reviewing Azure deployment errors, checking resource properties, correcting references, and redeploying the updated templates.

### Lessons Learned

A successful Bicep compilation does not guarantee that Azure will accept every resource configuration.

Deployment failures may result from:

- Invalid resource relationships.
- Unsupported property combinations.
- Missing resource associations.
- Incorrect resource references.
- Service specific provisioning requirements.

Azure deployment error messages are therefore an important troubleshooting resource.

### Status

Implemented.

---

# 6. Cost Management

## ADR-012: Evaluate Premium Security Costs

### Decision

Continue monitoring infrastructure costs using Azure Cost Management and Budgets.

### Estimated Monthly Cost

The initial V3 estimate is approximately **€302 per month**.

This is a planning estimate rather than a measured monthly bill.

### Reasoning

Azure Front Door Premium represents the primary increase in recurring infrastructure costs compared with Version 2.

The additional cost supports:

- Private Link origin connectivity.
- Advanced WAF functionality.
- Managed HTTPS.
- Global content delivery.
- Centralized routing and security controls.

### Trade-offs

For a small informational website, this architecture may be more expensive than necessary.

A simpler hosting solution could meet the basic business requirements at substantially lower cost. However, the purpose of V3 is also to explore enterprise oriented Azure security and networking features.

### Lessons Learned

Infrastructure architecture must balance security, functionality, complexity, and cost.

Additional security services introduce both financial and operational overhead.

Azure Budgets provides spending alerts but does not automatically prevent resource consumption or enforce a hard spending limit.

### Status

Cost evaluation completed; budget monitoring retained.

---

# 7. Current Architecture Limitations

## 7.1 Single Storage Origin

The architecture contains one Azure Storage origin. There is no secondary origin for automatic failover.

## 7.2 Manual Website Deployment

Website files are uploaded manually. There is no dedicated CI/CD pipeline for application deployment.

## 7.3 Storage Public Access Configuration

The Bicep template still enables public network access to support the initial website upload.

Public access must subsequently be disabled manually. This creates a risk of unintentionally reenabling public access during future deployments.

## 7.4 WAF Detection Mode

The WAF operates in Detection mode. Requests matching managed rules are monitored rather than blocked.

Full WAF enforcement has not yet been enabled.

## 7.5 Limited Monitoring

Dedicated diagnostic logging, WAF analysis, and operational alerting have not yet been fully implemented.

## 7.6 Deployment Automation

Infrastructure deployment is performed manually using Bicep.

Automated validation and deployment through GitHub Actions remain future improvements.

---

# 8. Future Improvements

## 8.1 Automate Infrastructure Validation

Introduce a GitHub Actions workflow to perform:

- Bicep compilation.
- Bicep linting.
- Azure deployment validation.
- Azure deployment what-if analysis.

## 8.2 Automate Infrastructure Deployment

Use GitHub Actions with OpenID Connect authentication to deploy infrastructure without storing long lived Azure client secrets.

## 8.3 Automate Website Deployment

Create a workflow to upload website assets to the Azure Storage `$web` container.

Investigate deployment methods that allow public network access to remain disabled throughout the deployment process.

## 8.4 Improve WAF Protection

Review WAF diagnostic logs and evaluate switching from Detection to Prevention mode.

Confirm that all publicly accessible custom domains receive the intended WAF protection.

## 8.5 Introduce Monitoring

Evaluate Azure Monitor and diagnostic logging for:

- Front Door requests.
- HTTP errors.
- Origin health.
- WAF rule matches.
- Storage metrics.

## 8.6 Improve Infrastructure Security

Align the Bicep configuration with the intended final security state.

Reduce manual configuration changes and eliminate unnecessary periods of public storage exposure.

---

# 9. Key Lessons Learned

### Private Networking

Private Link and public network access restrictions are separate mechanisms. Establishing private connectivity does not automatically make the origin private.

### DNS

DNS resolves hostnames but does not perform HTTP redirection. DNS delegation allows different DNS providers to manage different portions of a domain namespace.

### Azure Front Door

Custom domains, routes, origin groups, origins, and rule sets have different responsibilities. Understanding how these components interact is essential when implementing hostname based routing and redirection.

### HTTPS and Certificates

A hostname that only performs redirection still requires a valid TLS certificate when accessed over HTTPS.

### Infrastructure as Code

Modular Bicep architecture improves maintainability, but module dependencies must be designed carefully. Successful compilation and successful deployment are separate validation stages.

### Security

Security requires multiple coordinated controls rather than a single service. Private Link, restricted storage network access, WAF, and HTTPS each address different security requirements.

### Cost Management

More advanced security features introduce additional costs. The appropriate architecture depends on business requirements, acceptable risks, and available budget.

---

# 10. Conclusion

Version 3 extends the Firetruck Logistics website infrastructure from a basic Azure Front Door enabled static website into a more security focused cloud architecture.

The most significant changes are:

- Upgrading to Azure Front Door Premium.
- Introducing Private Link connectivity to the Storage origin.
- Restricting direct public access to the origin.
- Implementing a managed WAF policy.
- Delegating a subdomain to Azure DNS.
- Configuring alias DNS records and hostname redirection.
- Extending the modular Bicep deployment.

The implementation also introduced practical challenges involving resource dependencies, DNS delegation, Private Link approval, custom domain validation, and Azure Front Door routing.

Resolving these challenges provided a deeper understanding of how Azure networking, security, DNS, and Infrastructure as Code work together.

Although some deployment and security operations remain manual, Version 3 establishes a foundation for further automation and operational improvements.
