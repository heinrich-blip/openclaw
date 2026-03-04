#!/bin/bash

# OpenClaw Complete Setup Script
# This script automates the entire OpenClaw setup process
# Version: 1.0.0

set -e  # Exit on any error
set -u  # Exit on undefined variable

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_NAME="setup-openclaw.sh"
LOG_FILE="openclaw-setup-$(date +%Y%m%d-%H%M%S).log"
WORKSPACE_DIR="$HOME/openclaw-workspace"
AGENT_NAME="default-agent"
PRIMARY_MODEL="openai/gpt-5.1-codex"
FALLBACK_MODEL="anthropic/claude-sonnet-4-6"

# Function to log messages
log_message() {
    local level=$1
    local message=$2
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

# Function to print colored output
print_status() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check system requirements
check_system_requirements() {
    print_status "$BLUE" "🔍 Checking system requirements..."
    log_message "INFO" "Checking system requirements"
    
    # Check Node.js version
    if command_exists node; then
        NODE_VERSION=$(node --version | cut -d'v' -f2)
        NODE_MAJOR=$(echo $NODE_VERSION | cut -d'.' -f1)
        if [ "$NODE_MAJOR" -lt 22 ]; then
            print_status "$RED" "❌ Node.js version must be >=22.12.0 (found: $NODE_VERSION)"
            log_message "ERROR" "Node.js version $NODE_VERSION is too old"
            exit 1
        else
            print_status "$GREEN" "✅ Node.js version $NODE_VERSION detected"
            log_message "INFO" "Node.js version $NODE_VERSION detected"
        fi
    else
        print_status "$RED" "❌ Node.js is not installed. Please install Node.js >=22.12.0"
        log_message "ERROR" "Node.js not installed"
        exit 1
    fi
    
    # Check npm
    if command_exists npm; then
        NPM_VERSION=$(npm --version)
        print_status "$GREEN" "✅ npm version $NPM_VERSION detected"
        log_message "INFO" "npm version $NPM_VERSION detected"
    else
        print_status "$RED" "❌ npm is not installed"
        log_message "ERROR" "npm not installed"
        exit 1
    fi
    
    # Check git
    if command_exists git; then
        print_status "$GREEN" "✅ git is installed"
        log_message "INFO" "git is installed"
    else
        print_status "$YELLOW" "⚠️  git is not installed (recommended for development)"
        log_message "WARN" "git not installed"
    fi
    
    # Check disk space
    AVAILABLE_SPACE=$(df -h . | awk 'NR==2 {print $4}')
    print_status "$GREEN" "✅ Available disk space: $AVAILABLE_SPACE"
    log_message "INFO" "Available disk space: $AVAILABLE_SPACE"
}

# Function to install pnpm
install_pnpm() {
    print_status "$BLUE" "📦 Installing pnpm..."
    log_message "INFO" "Installing pnpm"
    
    if command_exists pnpm; then
        PNPM_VERSION=$(pnpm --version)
        print_status "$GREEN" "✅ pnpm version $PNPM_VERSION already installed"
        log_message "INFO" "pnpm version $PNPM_VERSION already installed"
    else
        npm install -g pnpm@10.23.0
        if [ $? -eq 0 ]; then
            print_status "$GREEN" "✅ pnpm installed successfully"
            log_message "INFO" "pnpm installed successfully"
        else
            print_status "$RED" "❌ Failed to install pnpm"
            log_message "ERROR" "Failed to install pnpm"
            exit 1
        fi
    fi
}

# Function to clone or update OpenClaw
setup_openclaw_repo() {
    print_status "$BLUE" "📂 Setting up OpenClaw repository..."
    log_message "INFO" "Setting up OpenClaw repository"
    
    if [ -d "$WORKSPACE_DIR" ]; then
        print_status "$YELLOW" "⚠️  Workspace directory already exists: $WORKSPACE_DIR"
        read -p "Do you want to remove it and clone fresh? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            rm -rf "$WORKSPACE_DIR"
            git clone https://github.com/openclaw/openclaw.git "$WORKSPACE_DIR"
        else
            print_status "$YELLOW" "Using existing workspace"
            cd "$WORKSPACE_DIR"
            git pull
        fi
    else
        git clone https://github.com/openclaw/openclaw.git "$WORKSPACE_DIR"
    fi
    
    cd "$WORKSPACE_DIR"
    print_status "$GREEN" "✅ Repository setup complete"
    log_message "INFO" "Repository setup complete"
}

# Function to install dependencies
install_dependencies() {
    print_status "$BLUE" "📚 Installing dependencies (this may take a few minutes)..."
    log_message "INFO" "Installing dependencies"
    
    pnpm install
    
    if [ $? -eq 0 ]; then
        print_status "$GREEN" "✅ Dependencies installed successfully"
        log_message "INFO" "Dependencies installed successfully"
    else
        print_status "$RED" "❌ Failed to install dependencies"
        log_message "ERROR" "Failed to install dependencies"
        exit 1
    fi
}

# Function to build the project
build_project() {
    print_status "$BLUE" "🏗️  Building OpenClaw..."
    log_message "INFO" "Building OpenClaw"
    
    pnpm build
    
    if [ $? -eq 0 ]; then
        print_status "$GREEN" "✅ Build completed successfully"
        log_message "INFO" "Build completed successfully"
    else
        print_status "$RED" "❌ Failed to build project"
        log_message "ERROR" "Failed to build project"
        exit 1
    fi
}

# Function to prompt for API keys
prompt_api_keys() {
    print_status "$PURPLE" "🔑 Setting up API keys..."
    log_message "INFO" "Setting up API keys"
    
    # Check if we already have API keys in env
    if [ -n "${OPENAI_API_KEY:-}" ]; then
        print_status "$GREEN" "✅ OpenAI API key found in environment"
        log_message "INFO" "OpenAI API key found in environment"
    else
        print_status "$YELLOW" "OpenAI API key not found in environment"
        read -p "Enter your OpenAI API key (or press Enter to skip): " OPENAI_KEY
        if [ -n "$OPENAI_KEY" ]; then
            export OPENAI_API_KEY="$OPENAI_KEY"
            echo "export OPENAI_API_KEY='$OPENAI_KEY'" >> ~/.bashrc
            print_status "$GREEN" "✅ OpenAI API key saved"
            log_message "INFO" "OpenAI API key saved"
        fi
    fi
    
    if [ -n "${ANTHROPIC_API_KEY:-}" ]; then
        print_status "$GREEN" "✅ Anthropic API key found in environment"
        log_message "INFO" "Anthropic API key found in environment"
    else
        print_status "$YELLOW" "Anthropic API key not found in environment"
        read -p "Enter your Anthropic API key (or press Enter to skip): " ANTHROPIC_KEY
        if [ -n "$ANTHROPIC_KEY" ]; then
            export ANTHROPIC_API_KEY="$ANTHROPIC_KEY"
            echo "export ANTHROPIC_API_KEY='$ANTHROPIC_KEY'" >> ~/.bashrc
            print_status "$GREEN" "✅ Anthropic API key saved"
            log_message "INFO" "Anthropic API key saved"
        fi
    fi
    
    # GitHub token check
    if [ -n "${GITHUB_TOKEN:-}" ]; then
        print_status "$GREEN" "✅ GitHub token found in environment"
        log_message "INFO" "GitHub token found in environment"
    else
        print_status "$YELLOW" "⚠️  GitHub token not found in environment"
        echo "Note: GitHub token is optional but recommended for Copilot features"
    fi
}

# Function to configure OpenClaw
configure_openclaw() {
    print_status "$BLUE" "⚙️  Configuring OpenClaw..."
    log_message "INFO" "Configuring OpenClaw"
    
    # Run the configure command non-interactively with defaults
    print_status "$CYAN" "Running initial configuration..."
    
    # Create config directory if it doesn't exist
    mkdir -p ~/.openclaw/agents/main/agent
    
    # Generate config with models
    cat > ~/.openclaw/openclaw.json << EOF
{
  "meta": {
    "lastTouchedVersion": "2026.3.3",
    "lastTouchedAt": "$(date -Iseconds)"
  },
  "wizard": {
    "lastRunAt": "$(date -Iseconds)",
    "lastRunVersion": "2026.3.3",
    "lastRunCommand": "configure",
    "lastRunMode": "local"
  },
  "auth": {
    "profiles": {
      "anthropic:default": {
        "provider": "anthropic",
        "mode": "api_key"
      },
      "openai:default": {
        "provider": "openai",
        "mode": "api_key"
      }
    }
  },
  "agents": {
    "defaults": {
      "model": {
        "primary": "$PRIMARY_MODEL",
        "fallbacks": [
          "$FALLBACK_MODEL",
          "openai/gpt-5.1-codex-max",
          "openai/gpt-5.1-codex-mini",
          "openai/gpt-5.2",
          "openai/gpt-5.2-chat-latest",
          "openai/gpt-5.2-pro",
          "openai/gpt-5.3-codex",
          "openai/gpt-5.3-codex-spark",
          "openai/gpt-5.2-codex",
          "openai/o3",
          "openai/o3-deep-research",
          "openai/o3-mini",
          "openai/o3-pro",
          "openai/o4-mini",
          "openai/o4-mini-deep-research",
          "openrouter/anthropic/claude-3.7-sonnet",
          "openrouter/anthropic/claude-3.5-sonnet",
          "anthropic/claude-sonnet-4-6"
        ]
      },
      "models": {
        "$PRIMARY_MODEL": {
          "alias": "GPT"
        },
        "$FALLBACK_MODEL": {},
        "openai/gpt-5.1-codex-max": {},
        "openai/gpt-5.1-codex-mini": {},
        "openai/gpt-5.2": {},
        "openai/gpt-5.2-chat-latest": {},
        "openai/gpt-5.2-pro": {},
        "openai/gpt-5.3-codex": {},
        "openai/gpt-5.3-codex-spark": {},
        "openai/gpt-5.2-codex": {},
        "openai/o3": {},
        "openai/o3-deep-research": {},
        "openai/o3-mini": {},
        "openai/o3-pro": {},
        "openai/o4-mini": {},
        "openai/o4-mini-deep-research": {},
        "openrouter/anthropic/claude-3.7-sonnet": {},
        "openrouter/anthropic/claude-3.5-sonnet": {}
      },
      "workspace": "$HOME/.openclaw/workspace",
      "compaction": {
        "mode": "safeguard"
      },
      "maxConcurrent": 4,
      "subagents": {
        "maxConcurrent": 8
      }
    }
  },
  "messages": {
    "ackReactionScope": "group-mentions"
  },
  "commands": {
    "native": "auto",
    "nativeSkills": "auto",
    "restart": true,
    "ownerDisplay": "raw"
  },
  "gateway": {
    "mode": "local",
    "controlUi": {
      "allowedOrigins": [
        "http://localhost:18789",
        "http://127.0.0.1:18789",
        "http://0.0.0.0:18789"
      ]
    }
  }
}
EOF
    
    print_status "$GREEN" "✅ Configuration created successfully"
    log_message "INFO" "Configuration created successfully"
}

# Function to create agents
create_agents() {
    print_status "$BLUE" "🤖 Creating agents..."
    log_message "INFO" "Creating agents"
    
    # Create main agent
    npx openclaw agents create "$AGENT_NAME" --model GPT
    
    if [ $? -eq 0 ]; then
        print_status "$GREEN" "✅ Agent '$AGENT_NAME' created successfully"
        log_message "INFO" "Agent '$AGENT_NAME' created"
    else
        print_status "$YELLOW" "⚠️  Could not create agent (may already exist)"
        log_message "WARN" "Agent creation failed or already exists"
    fi
    
    # Create additional specialized agents
    npx openclaw agents create coder --model GPT --instructions "You are an expert software engineer"
    npx openclaw agents create assistant --model "$FALLBACK_MODEL" --instructions "You are a helpful general assistant"
    
    print_status "$GREEN" "✅ Additional agents created"
    log_message "INFO" "Additional agents created"
}

# Function to setup model aliases
setup_aliases() {
    print_status "$BLUE" "🔤 Setting up model aliases..."
    log_message "INFO" "Setting up model aliases"
    
    # Create useful aliases
    npx openclaw models alias create sonnet "$FALLBACK_MODEL" 2>/dev/null || true
    npx openclaw models alias create claude "$FALLBACK_MODEL" 2>/dev/null || true
    npx openclaw models alias create o3-mini openai/o3-mini 2>/dev/null || true
    npx openclaw models alias create gpt4 openai/gpt-5.2-pro 2>/dev/null || true
    
    print_status "$GREEN" "✅ Model aliases created"
    log_message "INFO" "Model aliases created"
}

# Function to start gateway
start_gateway() {
    print_status "$BLUE" "🚀 Starting OpenClaw gateway..."
    log_message "INFO" "Starting OpenClaw gateway"
    
    # Start gateway in background
    cd "$WORKSPACE_DIR"
    nohup pnpm gateway:dev > gateway.log 2>&1 &
    GATEWAY_PID=$!
    
    # Wait for gateway to start
    sleep 5
    
    if kill -0 $GATEWAY_PID 2>/dev/null; then
        print_status "$GREEN" "✅ Gateway started successfully (PID: $GATEWAY_PID)"
        echo $GATEWAY_PID > ~/.openclaw/gateway.pid
        log_message "INFO" "Gateway started with PID: $GATEWAY_PID"
    else
        print_status "$RED" "❌ Gateway failed to start"
        log_message "ERROR" "Gateway failed to start"
        cat gateway.log
    fi
}

# Function to verify installation
verify_installation() {
    print_status "$BLUE" "✅ Verifying installation..."
    log_message "INFO" "Verifying installation"
    
    echo -e "\n${CYAN}=== OpenClaw Status ===${NC}"
    npx openclaw status 2>/dev/null || echo "⚠️  Gateway may not be running"
    
    echo -e "\n${CYAN}=== Available Models ===${NC}"
    npx openclaw models list 2>/dev/null || echo "⚠️  Could not list models"
    
    echo -e "\n${CYAN}=== Agents ===${NC}"
    npx openclaw agents list 2>/dev/null || echo "⚠️  Could not list agents"
    
    echo -e "\n${CYAN}=== Aliases ===${NC}"
    npx openclaw models aliases list 2>/dev/null || echo "⚠️  Could not list aliases"
    
    log_message "INFO" "Verification complete"
}

# Function to create useful scripts
create_helper_scripts() {
    print_status "$BLUE" "📝 Creating helper scripts..."
    log_message "INFO" "Creating helper scripts"
    
    # Create start script
    cat > ~/start-openclaw.sh << 'EOF'
#!/bin/bash
cd ~/openclaw-workspace
pnpm gateway:dev
EOF
    chmod +x ~/start-openclaw.sh
    
    # Create stop script
    cat > ~/stop-openclaw.sh << 'EOF'
#!/bin/bash
if [ -f ~/.openclaw/gateway.pid ]; then
    kill $(cat ~/.openclaw/gateway.pid) 2>/dev/null
    rm ~/.openclaw/gateway.pid
    echo "Gateway stopped"
else
    pkill -f "node.*gateway" 2>/dev/null && echo "Gateway stopped" || echo "Gateway not running"
fi
EOF
    chmod +x ~/stop-openclaw.sh
    
    # Create alias script
    cat > ~/openclaw-aliases.sh << 'EOF'
# OpenClaw Aliases
alias oc='npx openclaw'
alias oc-status='npx openclaw status'
alias oc-models='npx openclaw models list'
alias oc-agents='npx openclaw agents list'
alias oc-chat='npx openclaw agent --agent default-agent --interactive'
alias oc-logs='tail -f ~/openclaw-workspace/gateway.log'
alias oc-tui='npx openclaw tui'
EOF
    
    # Add to bashrc if not already there
    if ! grep -q "openclaw-aliases.sh" ~/.bashrc; then
        echo "source ~/openclaw-aliases.sh" >> ~/.bashrc
    fi
    
    print_status "$GREEN" "✅ Helper scripts created in home directory"
    log_message "INFO" "Helper scripts created"
}

# Function to print summary
print_summary() {
    print_status "$PURPLE" "
═══════════════════════════════════════════════════════════════
🎉 OpenClaw Setup Complete! 🎉
═══════════════════════════════════════════════════════════════

📋 Setup Summary:
   • Workspace: $WORKSPACE_DIR
   • Primary Model: $PRIMARY_MODEL (alias: GPT)
   • Fallback Model: $FALLBACK_MODEL
   • Default Agent: $AGENT_NAME

🚀 Quick Start Commands:
   • Start gateway:    ~/start-openclaw.sh
   • Stop gateway:     ~/stop-openclaw.sh
   • Check status:     npx openclaw status
   • List models:      npx openclaw models list
   • Chat with agent:  npx openclaw agent --agent $AGENT_NAME --interactive
   • Open TUI:         npx openclaw tui

🌐 Control UI:
   • URL: http://localhost:18789
   • Login with your GitHub account

📝 Useful Aliases (added to bashrc):
   • oc          → npx openclaw
   • oc-status   → check status
   • oc-models   → list models
   • oc-agents   → list agents
   • oc-chat     → interactive chat
   • oc-tui      → terminal UI

📁 Important Files:
   • Config:      ~/.openclaw/openclaw.json
   • Log file:    $LOG_FILE
   • Gateway log: ~/openclaw-workspace/gateway.log

🔍 Next Steps:
   1. Start the gateway: ./start-openclaw.sh
   2. Open Control UI: http://localhost:18789
   3. Try a test message: oc-chat
   4. Check the logs: oc-logs

═══════════════════════════════════════════════════════════════
${NC}"
    
    log_message "INFO" "Setup complete summary displayed"
}

# Main function
main() {
    print_status "$PURPLE" "
╔══════════════════════════════════════════════════════════════╗
║     🦞 OpenClaw Complete Setup Script v1.0.0 🦞             ║
║     Multi-channel AI Gateway with Extensible Messaging       ║
╚══════════════════════════════════════════════════════════════╝
"
    
    log_message "INFO" "Starting OpenClaw setup"
    
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --agent-name)
                AGENT_NAME="$2"
                shift 2
                ;;
            --primary-model)
                PRIMARY_MODEL="$2"
                shift 2
                ;;
            --fallback-model)
                FALLBACK_MODEL="$2"
                shift 2
                ;;
            --workspace)
                WORKSPACE_DIR="$2"
                shift 2
                ;;
            --help)
                echo "Usage: $0 [options]"
                echo "Options:"
                echo "  --agent-name NAME     Set default agent name (default: default-agent)"
                echo "  --primary-model MODEL Set primary model (default: openai/gpt-5.1-codex)"
                echo "  --fallback-model MODEL Set fallback model (default: anthropic/claude-sonnet-4-6)"
                echo "  --workspace DIR       Set workspace directory"
                echo "  --help                Show this help"
                exit 0
                ;;
            *)
                print_status "$RED" "Unknown option: $1"
                exit 1
                ;;
        esac
    done
    
    # Run setup steps
    check_system_requirements
    install_pnpm
    setup_openclaw_repo
    install_dependencies
    build_project
    prompt_api_keys
    configure_openclaw
    create_agents
    setup_aliases
    create_helper_scripts
    
    # Ask if user wants to start gateway now
    print_status "$YELLOW" "
Do you want to start the OpenClaw gateway now? (y/n): "
    read -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        start_gateway
    fi
    
    verify_installation
    print_summary
    
    log_message "INFO" "OpenClaw setup completed successfully"
    print_status "$GREEN" "✅ Setup complete! Check $LOG_FILE for detailed logs"
}

# Run main function with all arguments
main "$@"
