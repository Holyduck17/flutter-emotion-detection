// API Configuration
// Replace 'YOUR_HUGGING_FACE_API_KEY' with your actual API key from huggingface.co

class AppConfig {
  // Hugging Face API Key
  // Get it from: https://huggingface.co/settings/tokens
  static const String huggingFaceApiKey = 'YOUR_HUGGING_FACE_API_KEY';

  // Validate if API key is configured
  static bool get isApiKeyConfigured {
    return huggingFaceApiKey != 'YOUR_HUGGING_FACE_API_KEY' && huggingFaceApiKey.isNotEmpty;
  }

  // Get the API key
  static String getApiKey() {
    if (!isApiKeyConfigured) {
      throw Exception('Hugging Face API key not configured. Please set it in lib/config/app_config.dart');
    }
    return huggingFaceApiKey;
  }
}
