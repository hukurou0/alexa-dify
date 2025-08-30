# Alexa × Dify

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)  
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg?style=flat-square)](http://makeapullrequest.com)  
[![Contributions Welcome](https://img.shields.io/badge/contributions-welcome-brightgreen.svg?style=flat)](https://github.com/yourusername/alexa-dify/issues)

Amazon AlexaからDifyのAI機能を音声で操作できるようにする統合プロジェクトです。

---

## 🌟 概要

**Alexa × Dify** は、Amazon Alexaと[Dify](https://dify.ai/)のAIオーケストレーション機能を橋渡しするオープンソース統合プロジェクトです。  
これにより、開発者はAlexa対応デバイスを介して **音声で自然に操作できるAIアプリケーション** を構築し、日常生活や業務にシームレスに組み込めます。

---

## ✨ 主な機能

- 🎙️ **音声ファーストのAI体験**: Alexaを通じた自然言語インタラクション  
- 🔗 **Dify API連携**: ワークフローオーケストレーションやモデル管理機能を活用  
- ☁️ **AWS Lambda デプロイ**: 効率的なサーバーレス構成   

---

## 🏗️ アーキテクチャ

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Alexa     │────▶│  AWS Lambda │────▶│    Dify     │
│  デバイス    │◀────│   関数      │◀────│     API     │
└─────────────┘     └─────────────┘     └─────────────┘
```

## 📋 前提条件

- Amazon 開発者アカウント  
- AWS アカウント（Lambda権限付き）  
- Dify アカウント & APIクレデンシャル  
- Python **3.13** 以上  
- Docker  
- AWS CLI 設定済み環境  

---

## 🚀 クイックスタート

### 1. リポジトリのクローン

```bash
git clone https://github.com/yourusername/alexa-dify.git
cd alexa-dify
```

### 2. 環境の準備

```bash
# Python依存関係管理ツール uv のインストール（必要な場合）
pip install uv

# 依存関係のインストール
uv sync
```

### 3. 設定

ルートディレクトリに `.env` ファイルを作成:

```env
DIFY_API_KEY=your_dify_api_key
DIFY_API_URL=https://api.dify.ai
ALEXA_SKILL_ID=your_alexa_skill_id
```

### 4. AWS Lambda へのデプロイ

```bash
# デプロイスクリプトに実行権限を付与
chmod +x create_lambda.sh

# AWS へデプロイ
./create_lambda.sh
```

### 5. Alexa スキル設定

1. [Alexa開発者コンソール](https://developer.amazon.com/alexa/console/ask) にアクセス
2. 新規スキルを作成（または既存スキルを利用）
3. エンドポイントに Lambda ARN を設定
4. 呼び出し名 & インテントを定義

### 6. テスト

1. Alexa 開発者コンソールのシミュレーターで動作確認
2. 実機でスキルを有効化し、  
「アレクサ、〇〇を開いて」と話しかけてテスト


## 📚 ドキュメント

以下を含む詳細なドキュメント:
- ステップバイステップのセットアップガイド
- 開発ワークフロー
- デモアプリケーション

詳しくは [noteの詳細ガイド(作成中)](https://note.com/example) をご覧ください。

## 🤝 コントリビューション

作成中

## 🐛 バグ報告

バグを見つけた場合は、明確な説明と再現手順を含めて [issue を作成](https://github.com/yourusername/alexa-dify/issues/new?template=bug_report.md) してください。

## 💡 機能リクエスト

新しいアイデアは大歓迎です！[issue を作成](https://github.com/yourusername/alexa-dify/issues/new?template=feature_request.md) して議論しましょう。

## 📜 ライセンス
このプロジェクトは MIT Licenseの下で公開されています。

## 🙏 謝辞

- [Dify](https://dify.ai/) - 強力なAIオーケストレーションプラットフォームの提供
- 改善に貢献してくださるすべてのコントリビューターの皆さま
