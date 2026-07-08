#!/usr/bin/env python3
import os
import sys
import json
from urllib.request import Request, urlopen
from urllib.error import HTTPError

# Configurable constants
REPO_OWNER = "OpenTenBase"
REPO_NAME = "OpenTenBase"
ISSUE_NUMBER = 199
COMMENT_FILE = os.path.join(os.path.dirname(__file__), "github_comment.md")

def main():
    print("======================================================================")
    print(" GitHub Issue Comment Posting Tool")
    print("======================================================================")

    # 1. Read token from user input securely
    token = input("请输入您的 GitHub Personal Access Token (PAT): ").strip()
    if not token:
        print("错误: Token 不能为空！")
        sys.exit(1)

    # 2. Check and read comment file
    if not os.path.exists(COMMENT_FILE):
        print(f"错误: 找不到回复内容文件 {COMMENT_FILE}")
        sys.exit(1)

    with open(COMMENT_FILE, "r", encoding="utf-8") as f:
        body_content = f.read()

    # 3. Form API URL
    url = f"https://api.github.com/repos/{REPO_OWNER}/{REPO_NAME}/issues/{ISSUE_NUMBER}/comments"
    
    # 4. Form payload and request headers
    payload = json.dumps({"body": body_content}).encode("utf-8")
    req = Request(url, data=payload, method="POST")
    req.add_header("Authorization", f"Bearer {token}")
    req.add_header("Accept", "application/vnd.github.v3+json")
    req.add_header("Content-Type", "application/json")
    req.add_header("User-Agent", "OpenTenBase-Deliverables-Submitter")

    print(f"\n正在发送评论到 {REPO_OWNER}/{REPO_NAME} Issue #{ISSUE_NUMBER}...")

    # 5. Send POST request
    try:
        with urlopen(req) as response:
            resp_body = response.read().decode("utf-8")
            resp_data = json.loads(resp_body)
            print("\n======================================================================")
            print("🎉 评论提交成功！")
            print("======================================================================")
            print(f"评论链接: {resp_data.get('html_url')}")
    except HTTPError as e:
        print("\n======================================================================")
        print("❌ 提交失败！")
        print("======================================================================")
        print(f"HTTP Status: {e.code}")
        try:
            error_data = json.loads(e.read().decode("utf-8"))
            print(f"GitHub Error Message: {error_data.get('message')}")
            if "errors" in error_data:
                print("Detailed Errors:", json.dumps(error_data["errors"], indent=2))
        except Exception:
            print("无法读取详细的 GitHub 错误响应。")
    except Exception as e:
        print(f"\n发生未预期错误: {e}")

if __name__ == "__main__":
    main()
