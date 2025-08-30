# -*- coding: utf-8 -*-
import logging
import ask_sdk_core.utils as ask_utils
from ask_sdk_core.skill_builder import SkillBuilder
from ask_sdk_core.dispatch_components import AbstractRequestHandler
from ask_sdk_core.dispatch_components import AbstractExceptionHandler
import requests
import os

# ログの設定
logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)


class LaunchRequestHandler(AbstractRequestHandler):
    """Handler for Skill Launch."""

    def can_handle(self, handler_input):
        return ask_utils.is_request_type("LaunchRequest")(handler_input)

    def handle(self, handler_input):
        speak_output = "ようこそ, アレクサディファイです。「○○と伝えて」と言ってもらえるとディファイにお伝えします。"
        return (
            handler_input.response_builder.speak(speak_output)
            .ask(speak_output)
            .response
        )

class CustomPromptIntentHandler(AbstractRequestHandler):
    """Handler for Custom Prompt Intent."""

    def can_handle(self, handler_input):
        return ask_utils.is_intent_name("CustomPromptIntent")(handler_input)

    def handle(self, handler_input):
        # スロット 'prompt' の値を取得
        prompt_value = ask_utils.get_slot_value(handler_input, "prompt")
        
        # ユーザーの発言内容をログに出力
        logger.info(f"ユーザーの発言内容: {prompt_value}")


        # Dify APIにリクエストを送信
        api_key = os.getenv('DIFY_API_KEY')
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
            logger.info(f"APIレスポンス: {response.json()}")
            response.raise_for_status()
            
            # レスポンスから回答を取得
            answer = response.json().get('data', {}).get('outputs', {}).get('output', 'すみません、回答を取得できませんでした。')
            speak_output = answer
        except Exception as e:
            logger.error(f"API呼び出しエラー: {str(e)}")
            speak_output = "申し訳ありません。現在サービスに問題が発生しています。"

        return (
            handler_input.response_builder.speak(speak_output)
            .ask("他にお手伝いできることはありますか？")
            .response
        )


class HelpIntentHandler(AbstractRequestHandler):
    """Handler for Help Intent."""

    def can_handle(self, handler_input):
        return ask_utils.is_intent_name("AMAZON.HelpIntent")(handler_input)

    def handle(self, handler_input):
        speak_output = (
            "「○○と伝えて」言ってもらえるとAIアシスタントさんにお伝えします。"
        )
        return (
            handler_input.response_builder.speak(speak_output)
            .ask(speak_output)
            .response
        )


class CancelOrStopIntentHandler(AbstractRequestHandler):
    """Single handler for Cancel and Stop Intent."""

    def can_handle(self, handler_input):
        return ask_utils.is_intent_name("AMAZON.CancelIntent")(
            handler_input
        ) or ask_utils.is_intent_name("AMAZON.StopIntent")(handler_input)

    def handle(self, handler_input):
        speak_output = "さようなら！"
        return handler_input.response_builder.speak(speak_output).response


class FallbackIntentHandler(AbstractRequestHandler):
    """Handler for Fallback Intent."""

    def can_handle(self, handler_input):
        return ask_utils.is_intent_name("AMAZON.FallbackIntent")(handler_input)

    def handle(self, handler_input):
        speech = "すみません、その指示はわかりません。他に何かありますか？"
        reprompt = "他に試したいことはありますか？"
        return handler_input.response_builder.speak(speech).ask(reprompt).response


class SessionEndedRequestHandler(AbstractRequestHandler):
    """Handler for Session End."""

    def can_handle(self, handler_input):
        return ask_utils.is_request_type("SessionEndedRequest")(handler_input)

    def handle(self, handler_input):
        return handler_input.response_builder.response


class IntentReflectorHandler(AbstractRequestHandler):
    """The intent reflector is used for interaction model testing and debugging.
    It will simply repeat the intent the user said.
    """

    def can_handle(self, handler_input):
        return ask_utils.is_request_type("IntentRequest")(handler_input)

    def handle(self, handler_input):
        intent_name = ask_utils.get_intent_name(handler_input)
        speak_output = f"あなたは {intent_name} を発話しました。"
        return handler_input.response_builder.speak(speak_output).response


class CatchAllExceptionHandler(AbstractExceptionHandler):
    """Generic error handling to capture any syntax or routing errors."""

    def can_handle(self, handler_input, exception):
        return True

    def handle(self, handler_input, exception):
        logger.error(exception, exc_info=True)
        speak_output = (
            "申し訳ありません、エラーが発生しました。もう一度お試しください。"
        )
        return (
            handler_input.response_builder.speak(speak_output)
            .ask(speak_output)
            .response
        )


# スキルビルダーの設定
sb = SkillBuilder()

# リクエストハンドラーの追加
sb.add_request_handler(LaunchRequestHandler())
sb.add_request_handler(CustomPromptIntentHandler())
sb.add_request_handler(HelpIntentHandler())
sb.add_request_handler(CancelOrStopIntentHandler())
sb.add_request_handler(FallbackIntentHandler())
sb.add_request_handler(SessionEndedRequestHandler())
sb.add_request_handler(IntentReflectorHandler())

# 例外ハンドラーの追加
sb.add_exception_handler(CatchAllExceptionHandler())

# Lambda ハンドラー
lambda_handler = sb.lambda_handler()