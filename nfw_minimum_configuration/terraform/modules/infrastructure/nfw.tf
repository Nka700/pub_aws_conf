############################
# Network Firewall rule groups
############################

# --- Priority 10: ALERTLIST ---
# domain list 型 ALERTLIST。マッチした通信のSNIをalertログに記録し、次のpriorityへ進む
resource "aws_networkfirewall_rule_group" "alert_domains" {
  capacity = 100
  name     = "${var.prefix}-rg-domain-alert"
  type     = "STATEFUL"

  rule_group {
    rules_source {
      rules_source_list {
        generated_rules_type = "ALERTLIST"
        target_types         = ["TLS_SNI"]
        targets              = var.allow_domains
      }
    }
    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  tags = { Name = "${var.prefix}-rg-domain-alert" }
}

# --- Priority 60: ALLOWLIST ---
# domain list 型で許可
resource "aws_networkfirewall_rule_group" "allow_domains" {
  capacity = 100
  name     = "${var.prefix}-rg-domain-allow"
  type     = "STATEFUL"

  rule_group {
    rules_source {
      rules_source_list {
        generated_rules_type = "ALLOWLIST"
        target_types         = ["TLS_SNI"]
        targets              = var.allow_domains
      }
    }
    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  tags = { Name = "${var.prefix}-rg-domain-allow" }
}

############################
# Managed rule group ARNs
############################
locals {
  managed_rule_groups = {
    20 = "BotNetCommandAndControlDomainsStrictOrder"
    30 = "AbusedLegitMalwareDomainsStrictOrder"
    40 = "MalwareDomainsStrictOrder"
    50 = "AbusedLegitBotNetCommandAndControlDomainsStrictOrder"
  }
}

############################
# Firewall Policy (STRICT_ORDER)
############################
resource "aws_networkfirewall_firewall_policy" "this" {
  name = "${var.prefix}-fw-policy"

  firewall_policy {
    stateless_default_actions          = ["aws:forward_to_sfe"]
    stateless_fragment_default_actions = ["aws:forward_to_sfe"]

    stateful_engine_options {
      rule_order = "STRICT_ORDER"
    }

    # drop_established: TCPハンドシェイクを許可し、確立後の通信のみdrop対象
    # alert_strict: マッチしない通信をalertログに記録
    # ※ AWSドキュメント推奨: domain listルールグループ使用時は drop_established を使用
    stateful_default_actions = ["aws:drop_established", "aws:alert_strict"]

    # 1. ALERTLIST (priority 10) - alertのみ、次へ進む
    stateful_rule_group_reference {
      priority     = 10
      resource_arn = aws_networkfirewall_rule_group.alert_domains.arn
    }

    # 2-5. AWS Managed domain rule groups
    dynamic "stateful_rule_group_reference" {
      for_each = local.managed_rule_groups
      content {
        priority     = stateful_rule_group_reference.key
        resource_arn = "arn:aws:network-firewall:${var.aws_region}:aws-managed:stateful-rulegroup/${stateful_rule_group_reference.value}"
      }
    }

    # 6. ALLOWLIST (priority 60) - domain list型で許可
    stateful_rule_group_reference {
      priority     = 60
      resource_arn = aws_networkfirewall_rule_group.allow_domains.arn
    }
  }

  tags = { Name = "${var.prefix}-fw-policy" }
}

############################
# Firewall
############################
resource "aws_networkfirewall_firewall" "this" {
  name                = "${var.prefix}-firewall"
  firewall_policy_arn = aws_networkfirewall_firewall_policy.this.arn
  vpc_id              = aws_vpc.this.id

  subnet_mapping {
    subnet_id = aws_subnet.firewall.id
  }

  delete_protection                 = false
  subnet_change_protection          = false
  firewall_policy_change_protection = false

  tags = { Name = "${var.prefix}-firewall" }
}

############################
# CloudWatch Logs
############################
resource "aws_cloudwatch_log_group" "nfw_alert" {
  name              = "/aws/network-firewall/${var.prefix}/alert"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "nfw_flow" {
  name              = "/aws/network-firewall/${var.prefix}/flow"
  retention_in_days = 7
}

resource "aws_networkfirewall_logging_configuration" "this" {
  firewall_arn = aws_networkfirewall_firewall.this.arn

  logging_configuration {
    log_destination_config {
      log_type = "ALERT"
      log_destination = {
        logGroup = aws_cloudwatch_log_group.nfw_alert.name
      }
      log_destination_type = "CloudWatchLogs"
    }

    log_destination_config {
      log_type = "FLOW"
      log_destination = {
        logGroup = aws_cloudwatch_log_group.nfw_flow.name
      }
      log_destination_type = "CloudWatchLogs"
    }
  }
}
