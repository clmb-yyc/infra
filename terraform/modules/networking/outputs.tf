output "vpc_id" {
  value = aws_vpc.clmb.id
}

output "public_subnet_ids" {
  value = [for subnet in aws_subnet.public : subnet.id]
}

output "alb_security_group_id" {
  value = aws_security_group.alb.id
}

output "app_security_group_ids" {
  value = { for k, sg in aws_security_group.app : k => sg.id }
}
