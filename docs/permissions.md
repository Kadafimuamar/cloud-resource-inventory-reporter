# Least-privilege AWS permissions

The reporter makes three read-only AWS CLI calls. It needs no write
permissions, and a broad managed read-only policy is not required.

| Tool call | IAM action | Scope |
| --- | --- | --- |
| `ec2 describe-instances` (per selected region) | `ec2:DescribeInstances` | EC2 `Describe*` actions do not support resource-level permissions, so `Resource` must be `"*"`. |
| `rds describe-db-instances` (per selected region) | `rds:DescribeDBInstances` | `"*"` lists every DB instance visible to the principal in the queried region. Narrowing to specific DB ARNs also narrows what the inventory can return. |
| `s3api list-buckets` (once) | `s3:ListAllMyBuckets` | `"*"`; this account-level list action is not scoped to individual bucket ARNs. |

## Example policy

Fabricated example only — review it against your own account before use:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "CloudResourceInventoryReporterReadOnly",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "rds:DescribeDBInstances",
        "s3:ListAllMyBuckets"
      ],
      "Resource": "*"
    }
  ]
}
```

## Limitations

- `"Resource": "*"` here does not grant writes; it reflects that these
  list/describe actions cannot all be narrowed to individual resource ARNs.
  The principal can therefore see the EC2 instances, RDS DB instances, and S3
  bucket names that these calls return for the account and queried regions.
  Treat the generated report as sensitive infrastructure data.
- Bucket names are returned without a region because the tool only calls
  `s3api list-buckets` once and deliberately does not query each bucket's
  location. The report therefore shows the S3 region as `not queried`.
  Determining bucket regions would be a separate call and permission.
- Organizations may impose additional service control policies (SCPs),
  permission boundaries, or role/session conditions. Those controls can deny
  a call even when this identity policy allows it, and this document does not
  replace them.
- The fixture mode (`-FixtureDirectory`) makes no AWS calls and needs no AWS
  permissions at all.

## References

- [Amazon EC2 identity-based policies](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/iam-policies-for-amazon-ec2.html)
- [Amazon RDS identity-based policies](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/UsingWithRDS.IAM.html)
- [Amazon S3 `ListBuckets` API](https://docs.aws.amazon.com/AmazonS3/latest/API/API_ListBuckets.html)
