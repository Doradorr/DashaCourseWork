# Встановлення .NET SDK

## macOS

### Варіант 1: Через Homebrew (потрібен пароль)
```bash
brew install --cask dotnet-sdk
```

### Варіант 2: Пряме завантаження (рекомендовано)
1. Відвідайте: https://dotnet.microsoft.com/download/dotnet/8.0
2. Завантажте .NET 8.0 SDK для macOS
3. Встановіть завантажений .pkg файл

### Варіант 3: Через Homebrew без cask
```bash
brew install dotnet
```

## Перевірка встановлення

Після встановлення перевірте:
```bash
dotnet --version
```

Має показати версію, наприклад: `8.0.xxx`

## Після встановлення

Поверніться до проєкту та виконайте:
```bash
dotnet build Library.sln
dotnet run --project Library.PL/Library.PL.csproj
```

