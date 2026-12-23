# AWS Secure VPC with Application Load Balancer

**Hands-on AWS mini project by Deepak Tripathi**  
Region: Asia Pacific (Mumbai), `ap-south-1` | Lab date: 23 December 2026

## Objective

Deploy two Ubuntu/Apache web servers in separate private subnets without public IP addresses. Expose the application through an internet-facing Application Load Balancer (ALB), provide outbound internet connectivity through a public NAT Gateway, and validate traffic distribution and failover.

## Architecture

```mermaid
flowchart TD
    Internet((Internet))
    IGW[Internet Gateway]
    Internet <-->|HTTP / return traffic| IGW
    subgraph VPC["my-vpc · 192.168.0.0/24"]
        subgraph A["Availability Zone ap-south-1a"]
            subgraph PA["public_subnet_1A"]
                ALBA[ALB node]
                NAT[Public NAT Gateway + Elastic IP]
            end
            subgraph PRA["private_subnet_1A"]
                EC1[WebServer-1 · Apache · Private IP only]
            end
        end
        subgraph B["Availability Zone ap-south-1b"]
            subgraph PB["public_subnet_2B"]
                ALBB[ALB node]
            end
            subgraph PRB["private_subnet_2B"]
                EC2[WebServer-2 · Apache · Private IP only]
            end
        end
        TG["my-Web-TG · HTTP:80 · Health check /"]
    end
    IGW --> ALBA
    IGW --> ALBB
    ALBA -. listener forwards to .-> TG
    ALBB -. listener forwards to .-> TG
    TG --> EC1
    TG --> EC2
    EC1 -->|Outbound internet| NAT
    EC2 -->|Outbound internet, cross-AZ| NAT
    NAT --> IGW
```

The two ALB nodes represent one logical ALB. The target group is a logical routing and health-check configuration, not an additional network hop. Private EC2 application traffic is accepted from the ALB security group only; the NAT Gateway supports outbound connections and their responses, not unsolicited inbound internet connections.

## Configuration

| Resource | Lab configuration |
|---|---|
| VPC | my-vpc, IPv4 CIDR 192.168.0.0/24 |
| Public subnet 1A | ap-south-1a, 192.168.0.0/26 |
| Public subnet 2B | ap-south-1b, 192.168.0.64/26 |
| Private subnet 1A | ap-south-1a |
| Private subnet 2B | ap-south-1b |
| Internet Gateway | my_IG, attached to my-vpc |
| NAT Gateway | my-NAT-Gateway, public and zonal, in public_subnet_1A |
| EC2 instances | WebServer-1 and WebServer-2, Ubuntu Linux, Apache, no public IPs |
| Target group | my-Web-TG, Instances, HTTP:80, IPv4, HTTP1 |
| Health check | HTTP, path / |
| ALB | MY-ALB, internet-facing, IPv4, public subnets in both AZs |
| Listener | HTTP:80, forward to my-Web-TG; target group stickiness off |

### Route tables

| Route table | Associated subnets | Destination | Target |
|---|---|---|---|
| RT-For-Public | Both public subnets | 192.168.0.0/24 | local |
| RT-For-Public | Both public subnets | 0.0.0.0/0 | Internet Gateway |
| RT-For-Private (main) | Both private subnets | 192.168.0.0/24 | local |
| RT-For-Private (main) | Both private subnets | 0.0.0.0/0 | NAT Gateway |

### Security groups

| Group | Inbound rule | Outbound lab requirement |
|---|---|---|
| ALB-SG | TCP 80 from 0.0.0.0/0 | Permit TCP 80 to private EC2 targets (including health checks) |
| EC2-Private-SG | TCP 80 from ALB-SG only | Permit outbound access through NAT for package installation |

No public SSH inbound rule is needed for the web application. Use Session Manager with suitable IAM permissions for private-instance administration if required.

## Reproducing the lab

1. Create the VPC and two public/private subnet pairs across two Availability Zones.
2. Attach an Internet Gateway; associate both public subnets with RT-For-Public and add the default IGW route.
3. Deploy a public zonal NAT Gateway with an Elastic IP in public_subnet_1A. Associate the private subnets with RT-For-Private and route their default IPv4 traffic to NAT.
4. Create the ALB and private EC2 security groups as above.
5. Launch one Ubuntu EC2 in each private subnet, disable public IPv4 assignment, and attach EC2-Private-SG. Paste the respective bootstrap script in Advanced details → User data.
   - [WebServer-1 bootstrap (blue)](user-data-webserver-1.sh)
   - [WebServer-2 bootstrap (green)](user-data-webserver-2.sh)
6. Create my-Web-TG with HTTP port 80, health check path /, and register the two instances.
7. Deploy an internet-facing ALB into both public subnets, attach ALB-SG and point the HTTP:80 listener at my-Web-TG.
8. Wait for the ALB to be active and verify target health. Open the ALB DNS name using HTTP.

## Test results

The load distribution and failover results below are from actual WSL terminal tests during the lab. Recovery is confirmed by the lab operator; a separate command transcript was not supplied. Replace the placeholder with your own ALB DNS name before running commands.

### Load distribution — both instances running

```bash
ALB_URL="http://YOUR-ALB-DNS-NAME"
for i in {1..20}; do
  curl -s "$ALB_URL/" | grep -oE 'WebServer-[12]' | head -n 1
done | sort | uniq -c
```

Observed:

```text
10 WebServer-1
10 WebServer-2
```

Both targets served requests, with a 50/50 split in this sample. This is an observed distribution, not a guarantee of an exact split in every test.

### Failover — WebServer-1 stopped

Initial distribution test:

```text
19 WebServer-2
```

One of 20 requests did not produce a matching server label. Its cause was not verified. After the transition, an HTTP status test returned:

```bash
for i in {1..20}; do
  curl -s -o /dev/null -w "%{http_code}\n" "$ALB_URL/"
done | sort | uniq -c
```

```text
20 200
```

The remaining server successfully handled the follow-up sample of 20 requests. This validates application availability after a single-instance failure, but does not prove zero downtime during the transition.

| Validation | Status |
|---|---|
| Public ALB website access | Passed |
| Both targets served requests | Passed |
| Single-instance failover after health transition | Passed |
| Recovery after restarting WebServer-1 | Passed (operator-confirmed) |

## Troubleshooting lesson

During ALB creation, the console reported a reachability warning because ALB-SG had zero inbound rules. Adding inbound TCP/80 from Anywhere-IPv4 and reselecting the security group resolved the warning. The backend targets remained private.

## Production considerations and cleanup

This is a cost-conscious lab, not a full production deployment. A single zonal NAT Gateway is a shared outbound dependency; a production design should evaluate a NAT Gateway per AZ or regional NAT, separate private route tables for zonal NAT, larger IP space, HTTPS with ACM, narrowly scoped security groups, Auto Scaling, monitoring, and VPC endpoints as appropriate.

ALB, EC2, EBS, NAT Gateway, public IPv4 and data usage may incur charges. After testing, delete the ALB and target group, terminate the lab EC2 instances, delete the NAT Gateway, release its Elastic IP, and verify that no unwanted EBS volumes or other billable resources remain.

## References

- [AWS: VPC with servers in private subnets and NAT](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-example-private-subnets-nat.html)
- [AWS: ALB security groups](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/load-balancer-update-security-groups.html)
- [AWS: Creating an Application Load Balancer](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/create-application-load-balancer.html)

Live DNS names, AWS account identifiers, public IP addresses and console screenshots containing account information have been intentionally omitted.
