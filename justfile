# Lista as receitas disponíveis
default:
    @just --list

# Ponto de entrada do projeto: gera e abre no Xcode
open: generate
    @echo "🚀 Abrindo projeto..."
    open MedReminder.xcodeproj

# Gera o .xcodeproj a partir do project.yml
generate:
    @echo "⚙️ Gerando projeto com XcodeGen..."
    xcodegen generate

# Formata o código com SwiftFormat
format:
    @echo "🎨 Formatando o código..."
    @Scripts/swiftformat.sh

# Roda o SwiftLint
lint:
    @Scripts/swiftlint.sh

# Testa só o pacote Core, sem compilar o app
test-core:
    swift test --package-path Core 2>&1 | grep -E "error|warning|passed|failed|Test run"

# Testa só o pacote Persistence, sem compilar o app
test-persistence:
    swift test --package-path Persistence 2>&1 | grep -E "error|warning|passed|failed|Test run"

# Incrementa o build number no project.yml
bump:
    @echo "🔢 Incrementando build number..."
    @Scripts/bump-build.sh
