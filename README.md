# Cloud Resource Inventory Reporter

A read-only PowerShell tool for a quick AWS inventory. It lists EC2 instances, RDS database instances, and S3 buckets, then writes CSV and JSON reports locally. The repository includes fabricated fixtures so anyone can try it without an AWS account.

## Quick start without cloud credentials

Install PowerShell 7, clone this repository, then run:

```powershell
./cloud-resource-inventory-reporter.ps1 -FixtureDirectory ./fixtures -Regions us-east-1
```

Find `inventory.csv` and `inventory.json` in `reports/`. The fixture contains one sample EC2 instance, one RDS database, and one S3 bucket. All identifiers are fabricated.

## Inventory your AWS account

Install [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html), configure an existing profile or role with read-only access, and verify `aws sts get-caller-identity` in your own terminal. Then run:

```powershell
./cloud-resource-inventory-reporter.ps1 -Regions us-east-1,us-west-2 -OutputDirectory ./reports
```

The tool calls `ec2 describe-instances`, `rds describe-db-instances` for each selected region, and `s3api list-buckets` once. Grant only the corresponding list/describe permissions and any organization-specific permissions needed to use your profile. See [docs/permissions.md](docs/permissions.md) for the exact IAM actions and an example least-privilege policy. AWS CLI handles pagination for these calls. The S3 bucket location is intentionally shown as `not queried`; this version does not determine bucket regions. It does not discover every AWS resource type or every region automatically.

The script stops on missing permissions or AWS CLI errors rather than creating a misleading partial report. It makes no cloud write calls. Local report files may reveal infrastructure names and identifiers; `reports/` is ignored by Git. Do not post live reports in issues or pull requests.

## Output fields

`CloudProvider`, `ResourceType`, `ResourceId`, `ResourceName`, `Status`, `Region`, `Details`. A zero-resource scan writes a CSV header and `[]` JSON. The output directory is created locally if needed.

## Tests and community

Install Pester 5 and run `Invoke-Pester -Path tests`. GitHub Actions runs the offline fixture suite for pull requests and pushes to main. See [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md), and [SECURITY.md](SECURITY.md). Open an issue for a bug or feature request; contributors are welcome to add more read-only resource types and providers with fabricated tests. A community takes participation, so discussions and issues are open for questions and proposals.

## License

[MIT](LICENSE). Maintained by CivicSpan IT Group. Commercial support: https://civicspanitgroup.com
