# Cloud-Native Retail Store Infrastructure on AWS EKS

### Infrastructure as Code • Kubernetes Orchestration • Gateway API • Progressive Delivery


## Overview
This project demonstrates end-to-end cloud-native delivery for a Retail Store application on AWS EKS. It covers provisioning infrastructure with Terraform, orchestrating Kubernetes workloads, managing traffic and canary deployments via the Kubernetes Gateway API, and troubleshooting integration configurations across the stack.

**The central engineering objective was to understand and implement the components required to run and manage a containerized application in a cloud environment.**


## Architecture and Engineering Workflow

```text
                 INFRASTRUCTURE LAYER

                       Terraform
                          |
             +------------+------------+
             |                         |
          S3 State                 AWS Provider
             |                         |
       Remote State              VPC Module
       + Locking                      |
                                  EKS Module
                                      |
                                 AWS EKS
                                      |
                              Kubernetes Cluster
                                      |
                 APPLICATION AND NETWORKING LAYER
                                      |
                             Retail Namespace
                                      |
                         +------------+------------+
                         |                         |
                      Stable UI                Canary UI
                         |                         |
                    Stable Service           Canary Service
                         |                         |
                         +------------+------------+
                                      |
                                  HTTPRoute
                                      |
                                    Gateway
                                      |
                                AWS load balancer 
                                      |
                               External Access
```

*Architecture represents the intended infrastructure and application traffic flow. The actual deployed state and controller reconciliation should be verified against the project evidence.*

## Technology Stack

-  AWS 
-  Terraform 
-  Amazon S3 
-  Docker 
-  Kubernetes 
-  Amazon EKS 
-  Helm 
-  Kubernetes Gateway API              
-  Prometheus, Grafana 
-  Git, GitHub 


## Engineering Implementation

### 01 — Terraform Infrastructure as Code

Designed a Terraform project structure using two seperate folder; infrastructure  and bootstrapping.

### Repository Structure

```text
retail-store-devops/
│
├── bootstrap/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tf
│
├── infrastructure/
│   ├── backend.tf
│   ├── providers.tf
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.
│   └── modules/
│   ├── vpc/
│   └── eks/
│   ├── Manifest/
│   ├── Helm/
│   ├── policies/
├   ├── monitoring/
│   
│
├── screenshots/
├── .gitignore
└── README.md
```

## — Boostrap (S3 bucket teraform_state)

- S3 bucket versioning to preserve previous state versions.
- Server-side encryption to protect stored state.
- Public access blocking to prevent public exposure.
- Bucket ownership controls.
- A separate state key for each environment.
- Native S3 state locking using use_lockfile = true, without creating a DynamoDB lock table.

**Engineering consideration:**

The bootstrap infrastructure is maintained separately because the remote state bucket must remain available while the main infrastructure is being managed or destroyed.

**Why S3 state locking using use_lockfile = true matters**
It stops two people from running Terraform at the same time and breaking your infrastructure, without needing DynamoDB.


## — AWS Networking (VPC) and EKS Infrastructure

Worked on the Terraform configuration for the AWS infrastructure required to support a Kubernetes environment.

### Infrastructure components:
**VPC**

- Using Terraform modules, I worked on provisioning a dedicated VPC across two Availability Zones.
- The network architecture includes:
- Two public subnets for Application Load Balancer discovery.
- Two private subnets for EKS worker nodes.
- Internet Gateway for public subnet connectivity.
- NAT Gateway for private subnet egress.
- Route tables for traffic management.
- Kubernetes subnet tags for load balancer discovery.

**EKS**
- Two on-demand m7.large worker nodes (2 vCPUs and  2GiB RAM each).
- Minimum, desired and maximum node sizes of 2/2/3.
- EKS cluster access entries.
- IAM roles and permissions.
- Core Kubernetes add-ons: VPC CNI, CoreDNS and kube-proxy.
- EBS CSI Driver integration using IAM Roles for Service Accounts (IRSA).
- An encrypted gp3 StorageClass with WaitForFirstConsumer.
- Connect the private suubnet to the EKS


**Terraform Architecture**

![alt text](./screenshot/Terraform-Architecture.PNG)



**TerraformOutput**

![alt text](./screenshot/terraform-output.PNG)





## Validation Workflow

### Terraform

```bash
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

### 02  Configuration of the AWS load balancer controller
Install it to  to read my gateway API resource, create and manages the AWS load balancer
steps includes; 
 - install IAM policy to help create and manage the AWs load balancer and also already create IAM role since its eneble  from the cluster using Invoke-WebRequest `
  -Uri "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v3.6.3/docs/install/iam_policy.json" `
  -OutFile "policies/aws-load-balancer-controller-v3.6.3.json"
  - installed Gateway API resources in from of CRDs
    Verify using kubectl api-resources --api-group=gateway.networking.k8s.io for GatewayClass, Gateway, HTTPRoute and GRPCRout 
    - kubectl api-resources --api-group=gateway.k8s.aws for TargetGroupConfiguration, LoadBalancerConfiguration
- created a aws-lbc-sa.yaml to give AWS Load Balancer Controller an identity that allows it to access AWS services securely.
    

   
    ![alt text](./screenshot/inspect-resourse-gateway-API.PNG)



  
  - Installer the ALB controller using helm and verify using kubectl get deployment aws-load-balancer-controller -n kube-system
    
    
   
    ![alt text](./screenshot/service-controller.PNG)



### AWS Load Balancer Controller

- Controller: v3.6.3
- Helm chart: 3.6.3
- Gateway API CRDs: v1.6.0
- AWS Gateway CRDs: controller v3.6.3
- Namespace: kube-system
- IAM authentication: IRSA
- ALB Gateway API: Enabled

### 03 Depoloyment of Retail Applocation 
- Created four namespaceswhich inccludes; ratail (make retail gateway acess enabled), gateway-system, monitoring and Testing then verify using Kubectl get nasmespace
- Extract the AWS retail application manefest and added retail namespacece on each commponent
- All service usses the ClusterIP (internal service) 
- Apply for deployment using kubectl apply -f file.yaml 
- inspect if the pods are runing using kubectl get pod -A
- portforward with a temporary port and port of the UI


[Demo AWS retail app](./screenshot/portforward-deploy.mp4)


### 04 Connect Retail app-Load Balancer (ALB)-Kubernetes Gateway API.
- Created a yaml file alb-gateway.yaml containing configurations for GatewayClass, Gateway, HTTPRoute TargetGroupConfiguration and LoadBalancerConfiguration
- using the kubectl apply -f to deploy
- checked the gateway address using kubectl get gateway retail-gateway -n gateway-system look for:
   - Accepted: True
   - Programmed: True
   - An assigned address once the ALB has been provisioned.
- Tested the applicaton using the address




[Demo video AWS retail app using address](./screenshot/ALB-DNS.mp4)




### 05  Health check of catalog 
- i created a catalog-tgconfig.yaml to give access to the catalog through a target ip
- created a Http route [!http route]

(/infrastructure/manifest/retail-routes.yaml)
containing http route for  ui and catalog.The has catalog with a host name.

- deploy and inspect the httroute and gateway using kubectl get gateway,httproute -A 



[http route](./screenshot/catalog-nspect-httproute.PNG)



- test for catalog using using curl.exe -i `
  -H "Host: catalog-lab.example.test" `
  "http://$ALB_DNS/health"

  
 
 
  ![alt text](./screenshot/test-catalog.PNG)




### 06 — Progressive Delivery: Stable and Canary Deployment
Worked on a configuration-based canary deployment for the Retail Store UI.

The objective was to maintain an existing stable UI while introducing a second UI version and controlling traffic distribution through HTTPRoute.

**Implementation work:**

- Maintained separate stable UI and `ui-v2` workloads.
- Used the same application image with different configuration.
- Configured the canary UI with `RETAIL_UI_THEME=orange`.
- Applied disjoint Kubernetes selectors to distinguish the workloads.
- Created separate ClusterIP Services.
- Validated the stable and canary Services independently.
- Updated the existing ui route HTTPRoute.
- Configured weighted backend references.
- Avoided introducing competing catch-all routes
- send 100 request after configuration.
 
 
 [Demo canary vs stable](screenshot/canary-demo.mp4)


![alt](screenshot/canary-CSV-Report.PNG)


**Why this matters:**

Canary deployment provides a way to introduce application changes gradually while maintaining an existing version. Gateway API weighted routing provides control over how traffic is distributed between the two backends.

---
### 07 Monitoring and Observability
- Deployed Prometheus and Grafana on Amazon EKS using the Helm kube-prometheus-stack chart.
- Configured Prometheus with 24-hour data retention and 10Gi persistent storage backed by AWS EBS gp3.
- Secured Grafana admin credentials using a Kubernetes Secret.
- Enabled Alertmanager, Node Exporter and Kube State Metrics for cluster monitoring.
- Configured Grafana and Prometheus as private ClusterIP services and accessed them through port forwarding.

 [Demo grafana](screenshot/grafana-demo.mp4)


 [Demo prometheus](screenshot/prometheus-demo.mp4)



- Verified monitoring components, persistent storage and Prometheus scrape targets.
- Configured ServiceMonitor discovery for ui (/actuator/prometheus) and catalog (/metrics) with matching labels, fixed YAML indentation, and confirmed both targets are UP on localhost:8081.

**Prometheus Target catalog**

![alt text](./screenshot/target%20catalog.PNG)


**Prometheus Target UI**

![alt text](./screenshot/target%20UI.PNG)


 - Used http_server_requests_seconds_* (status) for ui and gin_* (code) for catalog.
- Dashboard & JSON: Exported the 7-panel Retail UI & Catalog Only Grafana JSON covering CPU, memory, restarts, up, request rate, 5xx ratio, and latency with live traffic data.


![alt text](./screenshot/grafana%20dashboard%20with%20panel.PNG)
 
 **Coomand used for monitoring and virtualization setup**
 
 kubectl create namespace monitoring -o yaml | kubectl apply -f -
kubectl -n monitoring create secret generic grafana-admin-credentials \
  --from-literal=admin-user=admin \
  --from-literal=admin-password='<strong-random-password>' \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n monitoring get secret grafana-admin-credentials

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
export MONITORING_CHART="96.9.1"
helm upgrade --install obs prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace --version "$MONITORING_CHART" \
  -f monitoring/values.yaml
helm -n monitoring status obs

kubectl get pods,svc,pvc -n monitoring

kubectl port-forward -n monitoring svc/obs-grafana 3000:80

kubectl port-forward -n monitoring svc/obs-kube-prometheus-stack-prometheus 9090:9090

## Task 10 — Load Testing, Alerts 

- **Controlled Load Test:** Ran a 3-minute load test (2–5 req/s) against the ALB and compared baseline vs. load metrics (CPU, memory, latency, and errors) in Grafana. 

**Report**
![alt text](./screenshot/grafana%20report.PNG)

**Baseline:**

![alt text](./screenshot/baseline.PNG)

![alt text](./screenshot/latency.PNG)

**load test**

![alt text](./screenshot/load.PNG)

![alt text](./screenshot/load-test.PNG)

- **PrometheusRule & Alertmanager Setup:** Created the `RetailTargetDown` alert rule (`retail-alert.yaml`) with the matching `release: obs` label selector so Prometheus loaded it and delivered alerts to Alertmanager.

### 08 Troubleshooting and Technical Problem Solving
- **UI Pod Stuck in `Pending`:** Insufficient worker node capacity kept the `ui` pod from scheduling. Diagnosed via `kubectl describe pod` and fixed by scaling up the EKS managed node group EC2 instance type.

- **Canary `ui-v2` Returning `503`:** A mismatched Service selector left `endpoints/ui-v2` as `<none>`. Fixed by updating the selector to match the pod labels (`app.kubernetes.io/name: ui-v2`, `version: canary`) and re-applying.

- **Missing Target & `RetailTargetDown` Alert:** Scaling the canary deployment to `0` cleared its endpoints and triggered `RetailTargetDown` in Alertmanager. Fixed by scaling back to `1`, confirming endpoint/ingress recovery, and verifying the alert resolved.

![alt text](./screenshot/alert.PNG)

**Diagnostic commands:**

```bash
kubectl get pods -A
kubectl get deployments -A
kubectl get services -A
kubectl describe pod POD_NAME -n NAMESPACE
kubectl describe service SERVICE_NAME -n NAMESPACE
kubectl scale deployment DEPLOYMANT_NAME -n NAMESPACE --replicas=1
```


## Project Evidence

Screenshots and configuration examples are included to demonstrate actual implementation.

- AWS Terraform Infrastructure Overview
- canary-CSV-Report
- canary-demo
- catalog-nspect-httproute
- inspect-resourse-gateway-API
- portforward-deploy
- service controller
- test-catalog
- target-catalog
- target-UI
