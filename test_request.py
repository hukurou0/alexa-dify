import requests
import os
import logging

# ログの設定
logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)

# Dify APIにリクエストを送信する関数
def send_request_to_dify(prompt_value):
    api_key = "app-lpwRtw93GhoMH9SieZidpI1b"
    headers = {
        'Authorization': f'Bearer {api_key}',
        'Content-Type': 'application/json'
    }
    data = {
        'inputs': {
            'input': prompt_value  # プロンプトをinputsに追加
        },
        'response_mode': 'blocking',  # Alexaではストリーミングは使用できないため
        'user': 'alexa-user'
    }

    try:
        response = requests.post(
            'https://api.dify.ai/v1/workflows/run',
            headers=headers,
            json=data
        )
        print(response.json())
        logger.info(f"APIレスポンス: {response.json()}")
        response.raise_for_status()
        
        # レスポンスから回答を取得
        answer = response.json().get('data', {}).get('outputs', {}).get('output', 'すみません、回答を取得できませんでした。')
        return answer
    except Exception as e:
        logger.error(f"API呼び出しエラー: {str(e)}")
        return "申し訳ありません。現在サービスに問題が発生しています。"

# テスト用のプロンプト
if __name__ == "__main__":
    test_prompt = "テストプロンプト"
    result = send_request_to_dify(test_prompt)
    print(f"APIからの応答: {result}") 