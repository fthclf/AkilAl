# AkılAl

AkılAl, ağırlıklı karar matrisleri ve AI destekli açıklamalar kullanarak kullanıcıların rasyonel kararlar almasına yardımcı olan bir Flutter mobil uygulamasıdır.

## Features

- **Decision Management**: Create and manage decisions with multiple options
- **Weighted Scoring**: Add factors with weights (1-5) and impacts (+1/-1) to systematically evaluate choices
- **AI-Powered Insights**: Get AI suggestions for factors and explanations for recommendations
- **Data Visualization**: View decision results through interactive charts
- **Secure Storage**: Firebase authentication and Firestore database integration
- **Clean Architecture**: Maintainable codebase following Clean Architecture principles

## Architecture

The application follows Clean Architecture with three layers:

- **Presentation Layer**: UI widgets, screens, and state management (Riverpod)
- **Domain Layer**: Business logic, entities, use cases, and repository interfaces
- **Data Layer**: Firebase integration, API clients, and repository implementations

## Setup Instructions

### Prerequisites

- Flutter SDK (3.9.2 or higher)
- Firebase project
- OpenRouter API account

### 1. Clone and Install Dependencies

```bash
git clone <repository-url>
cd ai_decision_assistant
flutter pub get
```

### 2. Firebase Configuration

1. Create a new Firebase project at [Firebase Console](https://console.firebase.google.com/)
2. Enable Authentication (Email/Password) and Firestore Database
3. Download configuration files:
   - **Android**: Download `google-services.json` and place in `android/app/`
   - **iOS**: Download `GoogleService-Info.plist` and place in `ios/Runner/`
   - **Web**: Copy your Firebase config and update `web/firebase-config.js`

### 3. Environment Variables

1. Copy `.env.example` to `.env`
2. Update the following variables:

```env
# OpenRouter API Configuration
OPENROUTER_API_KEY=your_actual_openrouter_api_key

# Firebase Configuration
FIREBASE_API_KEY=your_firebase_api_key
FIREBASE_APP_ID=your_firebase_app_id
FIREBASE_PROJECT_ID=your_firebase_project_id
FIREBASE_MESSAGING_SENDER_ID=your_messaging_sender_id
```

### 4. OpenRouter API Setup

1. Sign up at [OpenRouter](https://openrouter.ai/)
2. Create an API key
3. Add the API key to your `.env` file

### 5. Run the Application

```bash
flutter run
```

## Project Structure

```
lib/
├── core/                   # Core configuration and constants
│   ├── config.dart        # Environment variables and app config
│   └── constants.dart     # Application constants and enums
├── data/                  # Data layer
│   ├── models/           # Data transfer objects (DTOs)
│   ├── repositories/     # Repository implementations
│   └── services/         # External service integrations
├── domain/               # Domain layer
│   ├── entities/         # Business entities
│   ├── repositories/     # Repository interfaces
│   ├── services/         # Service interfaces
│   └── usecases/         # Business logic use cases
└── presentation/         # Presentation layer
    ├── providers/        # Riverpod state management
    ├── screens/          # Application screens
    └── widgets/          # Reusable UI components
```

## Dependencies

- **flutter_riverpod**: State management
- **firebase_core**: Firebase initialization
- **cloud_firestore**: Firestore database
- **firebase_auth**: Firebase authentication
- **fl_chart**: Data visualization
- **http**: HTTP client for API requests
- **equatable**: Value equality for entities

## Development Guidelines

1. Follow Clean Architecture principles
2. Use Riverpod for state management
3. Implement proper error handling
4. Write comprehensive tests (unit and property-based)
5. Follow Flutter best practices for UI development

## Testing

The application includes both unit tests and property-based tests:

```bash
# Run all tests
flutter test

# Run specific test files
flutter test test/domain/entities/
flutter test test/data/repositories/
```

## Contributing

1. Follow the existing code structure and patterns
2. Write tests for new functionality
3. Update documentation as needed
4. Follow the Clean Architecture principles

## License

This project is licensed under the MIT License - see the LICENSE file for details.