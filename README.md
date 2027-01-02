# Firetruck Logistics | Azure Static Website Hosting

**An evolving Azure infrastructure project: from basic static hosting to a security-focused architecture.**

## Project Overview

Firetruck Logistics is a fictional small logistics company that needs a reliable website to publish its services, pricing, and contact information. The business initially needs an affordable, low maintenance solution, but as its online presence grows, it also wants stronger origin protection and more control over incoming traffic. This project explores those trade offs through three successive Azure implementations, documenting not just what was deployed, but why the architecture changed.

**Current focus:** Version 3, a security focused implementation using Azure Front Door Premium, Private Link, WAF, and Azure DNS.

### Business requirements

| Initial requirements (V1–V2) | Additional security requirements (V3) |
| --- | --- |
| Cost effective hosting and low maintenance | Restrict direct public access to the Storage origin |
| HTTPS and a recognizable domain | Inspect requests using managed WAF rules |
| Global delivery and caching where useful | Use Private Link between Front Door and Storage |
| Repeatable infrastructure deployments | Manage a delegated subdomain through Azure DNS |
| Room for future growth | Maintain clear cost and operational trade offs |

> **Scope:** This is a static HTML/CSS/JavaScript website. There is no application backend or database. The learning focus is Azure infrastructure, networking, security, and Infrastructure as Code.

## Architecture

### V3: Security-focused architecture (latest)

**Canonical hostname:** `www.secure.firetrucklogistics.com`  
**Apex hostname:** `secure.firetrucklogistics.com` (configured for a permanent redirect to the canonical hostname)

**Request flow**

1. Cloudflare delegates the `secure.firetrucklogistics.com` DNS zone to Azure DNS.
2. Azure DNS resolves the requested hostname toward the Azure Front Door endpoint, using a CNAME for `www` or an alias A record at the zone apex.
3. Azure Front Door Premium accepts HTTPS traffic using managed TLS certificates.
4. The associated WAF policy inspects requests. **It currently runs in Detection mode**, so managed rule matches are logged rather than blocked.
5. Front Door applies routing and redirect rules. Eligible cached responses can be served from the edge.
6. For cache misses, Front Door connects to the Azure Storage static website origin using Private Link.

**Components**

- **Azure Front Door Premium:** Public entry point, HTTPS, caching, routing, and Private Link origin connectivity.
- **Azure Storage Static Website Hosting:** Serves the site assets; public network access is disabled manually after content upload.
- **WAF:** Microsoft managed rule set, initially deployed in Detection mode.
- **Azure DNS:** Authoritative for the delegated `secure.firetrucklogistics.com` zone.
- **Bicep:** Subscription scope deployment using reusable modules.

**Diagram:**  

![V3 infrastructure diagram](documentation/v3StorageAccountWebHostingSecure/v3Diagram.drawio.png)

### V2: Public delivery with Azure Front Door Standard

**Request flow:** Browser -> Cloudflare DNS/proxy -> Azure Front Door Standard → Azure Storage static website origin (public endpoint).

- **Cloudflare:** Parent domain DNS, proxy, and redirection from root to 'www'.
- **Azure Front Door Standard:** Managed HTTPS, routing, and CDN caching.
- **Azure Storage:** Static site content.
- **Bicep:** Modular infrastructure definition.

The V2 website uses `www.firetrucklogistics.com` as its canonical hostname. V2 remains a useful comparison point: HTTPS protects traffic in transit, but it does not by itself prevent direct access to the public Storage origin.

**Diagram:**  
![V2 infrastructure diagram](documentation/v2StorageAccountWebHosting/v2InfraDiagram.drawio.png)

## Project Evolution

| Version | Goal | Key technologies | Main outcome |
| --- | --- | --- | --- |
| **V1** | Get a static website online | Azure Storage, ARM templates | Learned Storage hosting and baseline configuration |
| **V2** | Add a custom domain and global delivery | Front Door Standard, Cloudflare, Bicep | Managed HTTPS, caching, routing, and repeatable infrastructure |
| **V3** | Secure the origin and expand DNS/security controls | Front Door Premium, Private Link, WAF, Azure DNS, Bicep | Private origin connectivity, delegated DNS, and hostname-based redirect configuration |

### Why V3?

V2 met the original business needs, but its public Storage endpoint could be accessed without passing through Front Door. V3 addresses that architectural weakness with Private Link and Storage network restrictions, while adding WAF and a separately delegated DNS zone. These controls increase complexity and cost, so the project also documents the operational consequences rather than treating Premium as an automatic upgrade for every small website.

## Implementation and Results

### Infrastructure as Code

The V3 deployment is split into six Bicep files:

| File | Responsibility |
| --- | --- |
| `main.bicep` | Subscription scope orchestration and resource group |
| `storageAccountModule.bicep` | Storage account and static website hosting |
| `azureFrontDoorModule.bicep` | Premium profile, endpoint, origin, routes, domains, security policy, redirect rules |
| `wafModule.bicep` | WAF policy and managed rules |
| `dnsModule.bicep` | Delegated Azure DNS zone |
| `dnsRecordsModule.bicep` | `www` CNAME and zone apex alias A record |

Separating the DNS zone and DNS record modules resolved a dependency cycle: Front Door needs the DNS zone resource ID, while DNS records need the Front Door endpoint output.

### Deployment approach

Infrastructure is deployed with Azure Bicep at subscription scope. The workflow is currently manual, not a complete one command deployment.

1. Deploy or update the infrastructure using the V3 Bicep templates.
2. Upload website files to the Storage `$web` container while the required upload access is available.
3. Approve the Front Door Private Link connection on the Storage side.
4. Verify that Front Door can retrieve the website content.
5. Disable public network access to Storage manually.
6. Validate custom domain HTTPS and the apex-to-`www` redirect.

**Important:** The current Storage Bicep configuration still sets `publicNetworkAccess: 'Enabled'` to support initial content upload. A future deployment may restore that setting unless the workflow is changed. This is a known IaC/security gap, not an automated end state.

### Validation checklist

- [x] V2 site available over HTTPS with a custom domain.
- [x] V3 infrastructure deployed with Azure Front Door Premium and Private Link configuration.
- [x] V3 canonical `www.secure.firetrucklogistics.com` website reached successfully.
- [x] Azure DNS delegated zone and CNAME/alias A records configured.
- [x] WAF policy configured in Detection mode.
- [x] Confirm final apex custom domain validation, certificate provisioning, and HTTP 301 redirect behavior.
- [x] Confirm Storage public network access remains disabled after the latest deployment.
- [ ] Automate secure website content deployment and infrastructure validation.

### Cost comparison

| Version | Initial estimated monthly cost | Context |
| --- | ---: | --- |
| V2 | ~€33 | Front Door Standard is the main recurring component |
| V3 | ~€302 | Front Door Premium is the main recurring component |

These are **project estimates, not actual bills or price guarantees**. Costs depend on requests, traffic, storage, and other Azure usage. Azure Budgets provide alerts but do not impose a hard spending cap.

## Challenges and Lessons Learned

| Challenge | What changed / what I learned |
| --- | --- |
| **Private Link versus public access** | Private Link establishes a private origin path; disabling Storage public network access is a separate setting. |
| **Private Link approval** | Creating the Front Door origin configuration is not sufficient until the private endpoint connection is approved. |
| **Circular Bicep dependencies** | Split DNS zone and record creation into separate modules so resource references flow in one direction. |
| **DNS apex versus `www`** | A zone apex cannot use an ordinary CNAME alongside SOA/NS records; an Azure DNS alias A record can target the Front Door endpoint. |
| **DNS versus HTTP redirect** | DNS resolves a hostname; Front Door must handle the HTTP 301 response through a route associated rule set. |
| **HTTPS on a redirect-only hostname** | The apex custom domain still needs a valid TLS certificate before an HTTPS redirect can be returned. |
| **WAF rollout** | Detection mode allows managed rules to be evaluated before enabling blocking in Prevention mode. |
| **Deployment errors** | Successful Bicep compilation does not guarantee that Azure resource relationships and service specific settings will deploy successfully. |

These issues shaped the final architecture and are documented in greater detail in the architecture decision records.

## Documentation

Architecture decisions explain the rationale, alternatives, trade offs, implementation challenges, and remaining limitations for each version:

- [V1 architecture decisions](documentation/v1StorageAccountWebHosting/v1ArchitectureDecisions.md)
- [V2 architecture decisions](documentation/v2StorageAccountWebHosting/v2ArchitectureDecisions.md)
- [V3 architecture decisions](documentation/v3StorageAccountWebHostingSecure/v3ArchitecturalDecisions.md)


## Next Steps

1. **Automate validation:** Use GitHub Actions for Bicep build, linting, validation, and what-if checks.
2. **Automate deployment:** Investigate GitHub Actions with Azure OIDC authentication and a secure content-upload path that does not require reopening public Storage access.
3. **Harden WAF:** Review logs and false positives, then evaluate Prevention mode and coverage for both custom domains.
4. **Improve observability:** Add Azure Monitor diagnostics for Front Door, WAF, and origin behavior.

## Project Status

**V3 infrastructure deployed, final apex redirect working, end-to-end security validation pending.** The canonical V3 website has been observed working over HTTPS. Infrastructure remains managed through Bicep, with some manual deployment and security steps still to be automated.

This repository is a hands on learning project. Its value is not only the deployed website, but also the documented progression from a simple hosting solution to a more security conscious Azure architecture, including the design decisions and trade offs along the way.
