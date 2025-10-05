# Dotfiles - Arch Linux Configuration

Personal dotfiles for Arch Linux with Hyprland, managed with symlinks.

## 🖥️ System Info

- **OS**: Arch Linux
- **WM**: Hyprland (Wayland)
- **Shell**: Zsh with Oh My Zsh + Powerlevel10k
- **Terminal**: Kitty
- **Status Bar**: Waybar
- **Editor**: Neovim

## 📁 Structure

```
dotfiles/
├── shell/               # Shell configurations
│   ├── .zshrc          # Main zsh config
│   ├── .bashrc         # Bash config
│   ├── .p10k.zsh       # Powerlevel10k theme
│   └── secrets.zsh.example  # Template for sensitive vars
│
├── config/              # Application configs
│   ├── hypr/           # Hyprland (modular config)
│   │   ├── hypr-conf/  # Modular configuration files
│   │   └── scripts/    # Hyprland scripts
│   ├── kitty/          # Kitty terminal
│   └── waybar/         # Waybar status bar
│
├── git/
│   └── .gitconfig      # Git configuration
│
├── scripts/             # Management scripts
│   ├── install.sh      # Install dotfiles (create symlinks)
│   ├── backup.sh       # Backup current configs
│   └── restore.sh      # Restore from backup
│
└── assets/
    └── screenshots/    # Screenshots of setup
```

## 🚀 Quick Start

### First Time Setup

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ```

2. **Create secrets file:**
   ```bash
   cp ~/dotfiles/shell/secrets.zsh.example ~/.zshenv.local
   vim ~/.zshenv.local  # Add your actual API keys
   ```

3. **Backup current configs (important!):**
   ```bash
   ./scripts/backup.sh
   ```

4. **Install dotfiles:**
   ```bash
   ./scripts/install.sh
   ```

5. **Reload shell:**
   ```bash
   exec zsh
   ```

### Manual Installation

If you prefer to do it manually:

```bash
# Backup first
tar -czf ~/dotfiles-backup-$(date +%Y%m%d).tar.gz \
  ~/.zshrc ~/.bashrc ~/.p10k.zsh ~/.gitconfig \
  ~/.config/{hypr,kitty,waybar}

# Create symlinks
ln -sf ~/dotfiles/shell/.zshrc ~/.zshrc
ln -sf ~/dotfiles/shell/.bashrc ~/.bashrc
ln -sf ~/dotfiles/shell/.p10k.zsh ~/.p10k.zsh
ln -sf ~/dotfiles/git/.gitconfig ~/.gitconfig

# Config directories
ln -sf ~/dotfiles/config/hypr ~/.config/hypr
ln -sf ~/dotfiles/config/kitty ~/.config/kitty
ln -sf ~/dotfiles/config/waybar ~/.config/waybar

# Create secrets file
cp ~/dotfiles/shell/secrets.zsh.example ~/.zshenv.local
```

## 🔧 Dependencies

### Required Packages
```bash
# Core
sudo pacman -S hyprland kitty waybar zsh git

# Hyprland extras
sudo pacman -S hypridle hyprlock hyprpaper

# Shell
yay -S oh-my-zsh-git zsh-theme-powerlevel10k-git

# Node.js version manager
curl -fsSL https://fnm.vercel.app/install | bash

# Bun runtime (optional)
curl -fsSL https://bun.sh/install | bash
```

## 📝 Configuration Highlights

### Shell (.zshrc)
- Clean, modular structure with sections
- Secrets separated to `~/.zshenv.local`
- Android SDK path configuration
- fnm (Node.js version manager)
- Bun runtime support
- Custom aliases: `claude`, `develop`

### Hyprland
- **Modular configuration** - Split into 15 separate files:
  - `animations.conf`, `autostart.conf`, `cursor.conf`
  - `decoration.conf`, `env.conf`, `general.conf`
  - `input.conf`, `keybinds.conf`, `layout.conf`
  - `monitor.conf`, `windowrules.conf`, `workspace.conf`
- Custom scripts for Bluetooth, Docker, workspace launching

### Kitty
- Custom theme and font configuration

### Waybar
- Custom styling and modules
- Integration scripts in `waybar/scripts/`

## 🔒 Security

**Important:** Never commit sensitive data!

- `~/.zshenv.local` contains API keys and is **NOT tracked**
- `.gitignore` excludes all sensitive patterns
- Template provided: `shell/secrets.zsh.example`

## 🔄 Updates

### Updating Dotfiles Repository

```bash
cd ~/dotfiles
git add .
git commit -m "Update configurations"
git push
```

### Pulling Updates

```bash
cd ~/dotfiles
git pull
# Symlinks automatically use updated files
```

## 🛟 Troubleshooting

### Restore from Backup

If something breaks:

```bash
# Using backup script
./scripts/restore.sh

# Or manually
cd ~
tar -xzf dotfiles-backup-YYYYMMDD.tar.gz
```

### Verify Symlinks

```bash
# Check if symlinks are valid
ls -la ~ | grep "\->"
ls -la ~/.config | grep "\->"
```

### Shell Won't Start

If zsh fails to start:
```bash
# Access TTY: Ctrl+Alt+F2
rm ~/.zshrc
mv ~/.zshrc.backup ~/.zshrc
# Return: Ctrl+Alt+F1
```

## 📸 Screenshots

*(Add screenshots of your setup here)*

## 🙏 Credits

- Inspired by [RyuZinOh's dotfiles](https://github.com/RyuZinOh/.dotfiles)
- [Arch Linux Wiki - Dotfiles](https://wiki.archlinux.org/title/Dotfiles)
- [Hyprland Documentation](https://wiki.hyprland.org/)

## 📄 License

Feel free to use and modify these dotfiles for your own setup.
