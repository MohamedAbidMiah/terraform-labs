terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.73.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.4.0"
    }
  }
}

provider "aws" {
  region  = "us-east-1"
  profile = "admin"
}

data "aws_instance" "web_server" {
  tags = {
    Name = "tf-web-server"
  }
  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

resource "aws_iam_role" "lambda_basic_execution_role" {
  name = "tf-lambda-basic-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "tf-lambda-basic-execution-role"
  }
}

resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_basic_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_function.py"
  output_path = "${path.module}/lambda_payload.zip"
}

resource "aws_lambda_function" "cpu_alarm_logger" {
  function_name = "tf-cpu-alarm-logger"
  role          = aws_iam_role.lambda_basic_execution_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.12"

  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  memory_size = 128
  timeout     = 30

  environment {
    variables = {
      INSTANCE_ID = data.aws_instance.web_server.id
    }
  }

  tags = {
    Name = "tf-cpu-alarm-logger"
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_basic_execution
  ]
}

resource "aws_cloudwatch_metric_alarm" "tf_cpu_high_alarm" {
  alarm_name          = "tf-cpu-high-alarm"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 50

  dimensions = {
    InstanceId = data.aws_instance.web_server.id
  }

  alarm_actions = [aws_lambda_function.cpu_alarm_logger.arn]

  alarm_description = "Alarm when CPU exceeds 50% for 5 minutes"
}

resource "aws_lambda_permission" "allow_cloudwatch_alarm" {
  statement_id  = "AllowExecutionFromCloudWatchAlarm"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.cpu_alarm_logger.function_name
  principal     = "lambda.alarms.cloudwatch.amazonaws.com"
  source_arn    = aws_cloudwatch_metric_alarm.tf_cpu_high_alarm.arn
}