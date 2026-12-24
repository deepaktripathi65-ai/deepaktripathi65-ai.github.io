# AWS Application Load Balancer — Path-Based Routing

**Hands-on AWS DevOps mini project by Deepak Tripathi**  
Region: Asia Pacific (Mumbai), `ap-south-1` | Lab date: 24 December 2026

## Objective

Build a new custom VPC from scratch, deploy three private Ubuntu/Apache EC2 instances using EC2 user data, and expose their websites through a single internet-facing Application Load Balancer (ALB). Route incoming HTTP requests to different applications based on the URL path, then connect a custom subdomain using Route 53.

## Architecture

```mermaid
flowchart TD
    User((Browser))
    DNS[Route 53 A Alias]
    User -->|DNS lookup| DNS
    DNS -. resolves ALB .-> ALB
    User -->|HTTP port 80| IGW[Internet Gateway]
    subgraph VPC["New VPC · 10.0.0.0/16"]
        subgraph PUBLIC["Two public subnets · ap-south-1a and ap-south-1b"]
            ALB["One internet-facing ALB across both AZs"]
            NAT["Public zonal NAT Gateway + Elastic IP · 1a"]
        end
        subgraph PRIVATE["Private subnet · 10.0.3.0/24 · ap-south-1a"]
            HOME["Home-Server · Ubuntu/Apache"]
            AWS["AWS-Server · Ubuntu/Apache"]
            AZURE["Azure-Server · Ubuntu/Apache"]
        end
        ALB -->|Default: Home-TG| HOME
        ALB -->|/aws/*: AWS-TG| AWS
        ALB -->|/azure/*: Azure-TG| AZURE
        HOME -. outbound internet .-> NAT
        AWS -. outbound internet .-> NAT
        AZURE -. outbound internet .-> NAT
    end
    IGW --> ALB
    NAT --> IGW
```

The target groups are logical routing and health-check configurations. The ALB forwards to private instance IPs. The NAT Gateway is used for outbound connectivity, not inbound web traffic.

## VPC and network configuration

| Resource | Configuration |
|---|---|
| VPC | my-vpc-new, 10.0.0.0/16 |
| Public subnet | public-subnet-new-1A, 10.0.1.0/24, ap-south-1a |
| Public subnet | public-subnet-new-2B, 10.0.2.0/24, ap-south-1b |
| Private subnet | private-subnet-new-1A, 10.0.3.0/24, ap-south-1a |
| Internet Gateway | Attached to my-vpc-new |
| NAT Gateway | Public, zonal, first public subnet, Elastic IP |
| ALB | Path-Routing-ALB; internet-facing, IPv4; both public subnets |
| Listener | HTTP:80 |
| EC2 | Three t3.micro instances, Ubuntu 24.04 LTS, Apache; private subnet, public IP disabled |

### Route tables

| Route table | Subnet association | Destination | Target |
|---|---|---|---|
| public-rt-new | Both public subnets | 10.0.0.0/16 | local |
| public-rt-new | Both public subnets | 0.0.0.0/0 | Internet Gateway |
| private-rt-new | Private subnet | 10.0.0.0/16 | local |
| private-rt-new | Private subnet | 0.0.0.0/0 | NAT Gateway |

### Security groups

| Group | Inbound | Outbound (lab) |
|---|---|---|
| SG-PathRouting-ALB | HTTP TCP/80 from 0.0.0.0/0 | All traffic |
| SG-PathRouting-EC2 | HTTP TCP/80 from SG-PathRouting-ALB only | All traffic |

The backend instances do not require a public IPv4 address or public SSH access.

## EC2 bootstrap scripts and target groups

Each instance has its own EC2 user data script to install and enable Apache, then create the appropriate HTML page.

| Instance | Bootstrap script | Target group | Health check path |
|---|---|---|---|
| Home-Server | [Home user data](user-data-home.sh) | Home-TG | / |
| AWS-Server | [AWS user data](user-data-aws.sh) | AWS-TG | /aws/ |
| Azure-Server | [Azure user data](user-data-azure.sh) | Azure-TG | /azure/ |

All target groups use instance targets, IPv4, HTTP/1.1, and port 80, each with one registered EC2 instance.

## Listener rules (final configuration)

| Priority | Path condition | Forward action |
|---|---|---|
| 100 | /azure/* | Azure-TG (100%) |
| 101 | /aws/* | AWS-TG (100%) |
| Default (last) | If no other rule applies | Home-TG (100%) |

The priorities are unique and the paths do not overlap. The default rule handles requests that do not match either explicit path rule. Target group stickiness is disabled. The ALB does not strip the path; the Apache directory structure matches the requested path.

## Setup procedure

1. Create a new custom VPC (VPC only) and manually create two public subnets and one private subnet.
2. Create and attach an Internet Gateway. Add the default internet route to the public route table and associate both public subnets.
3. Create a public NAT Gateway in the first public subnet, allocate its Elastic IP, and wait until available.
4. Associate the private subnet with the private route table and add the default NAT route.
5. Create the ALB and EC2 security groups with the inbound rules above.
6. Launch three private Ubuntu instances individually and paste their corresponding scripts under Advanced details → User data.
7. Create the three target groups and register exactly one corresponding instance in each.
8. Create an internet-facing Application Load Balancer using both public subnets and SG-PathRouting-ALB. Set the HTTP:80 default action to Home-TG.
9. Verify the Home page. Add the two path-based listener rules and check the target group associations and health.
10. In the existing Route 53 public hosted zone, create an A Alias record for a new subdomain, pointing to this ALB in Mumbai. Use simple routing and evaluate target health. Leave the existing root portfolio DNS record unchanged.

## Test results

The lab operator confirmed that all three paths worked using the ALB DNS name. The final listener configuration was reviewed in the AWS console screenshot. Route 53 custom-domain record creation was subsequently reported complete; independent DNS resolution and custom-domain HTTP status output were not supplied.

| Validation | Result |
|---|---|
| ALB active | Confirmed |
| Default Home page (/) | Passed, operator-confirmed |
| AWS page (/aws/) | Passed, operator-confirmed |
| Azure page (/azure/) | Passed, operator-confirmed |
| All three listener rules configured | Confirmed in console |
| Route 53 A Alias record | Created, operator-reported |

To repeat DNS and HTTP verification using WSL Ubuntu:

```bash
DOMAIN="YOUR-SUBDOMAIN"
dig "$DOMAIN" +short

BASE_URL="http://$DOMAIN"
for path in / /aws/ /azure/; do
  echo "Testing $path"
  curl -fsS "$BASE_URL$path" | grep -oE 'Welcome to (Home|AWS|Azure) Server'
  curl -s -o /dev/null -w 'HTTP %{http_code}\n' "$BASE_URL$path"
done
```

Expected: the corresponding server heading and HTTP 200 for each path. These commands are provided for reproducibility; they are not a fabricated terminal transcript.

## Troubleshooting lessons

- A subnet CIDR must fall inside the VPC CIDR; the actual VPC was 10.0.0.0/16, not 10.20.0.0/16.
- Explicitly associate the private subnet with the intended private route table and confirm the NAT route.
- An EC2 security group accidentally configured for TCP port 0 was corrected by creating a new HTTP/80 security group restricted to the ALB security group.
- A target group may initially show "None associated" or "Unused" until an ALB listener rule connects it.
- An initial Azure request returned Apache 404. The final rules and URLs were checked and the operator subsequently confirmed success; the exact initial 404 cause was not established.
- Use /aws/ and /azure/ with a trailing slash for these rules. To support the no-slash variants, add exact path values /aws and /azure to their respective conditions.

## Production considerations and cleanup

This is a learning lab, not a fully highly available production application: all three backend instances are in one AZ, each target group has one instance, and a single NAT Gateway provides outbound access. A production deployment should evaluate multi-AZ private subnets and redundant targets, Auto Scaling, resilient outbound connectivity, HTTPS with ACM, narrower outbound rules, logging and monitoring.

When the lab is finished, remove only its Route 53 alias record, delete the ALB and target groups, terminate the three lab instances, delete the NAT Gateway, release its Elastic IP, and clean up the lab-specific security groups, subnets, route tables, Internet Gateway and VPC as appropriate. ALB, EC2, NAT Gateway and related resources may incur charges until removed. Preserve the existing portfolio DNS and unrelated resources.

Account IDs, live infrastructure endpoints, keys and console screenshots containing account details are intentionally omitted.
