#!/bin/bash
# Manual Push to GitHub
# Run this in your local terminal (NOT on this server)

echo "🚀 Pushing Signal Dashboard to GitHub..."
echo ""

# Verify you're in the right directory
if [ ! -f "websocket_server.py" ]; then
    echo "❌ Error: Not in project directory"
    echo "   Run: cd path/to/signal-dashboard"
    exit 1
fi

# Check git is initialized
if [ ! -d ".git" ]; then
    echo "❌ Git not initialized"
    echo "   Run: git init"
    exit 1
fi

# Configure git (if not already done)
git config user.email "your-email@gmail.com"
git config user.name "Your Name"

# Set remote
git remote remove origin 2>/dev/null || true
git remote add origin https://github.com/August127/signal-dashboard-.git

# Verify repo exists
echo "🔍 Checking repository..."
curl -s https://api.github.com/repos/August127/signal-dashboard- | grep -q "\"id\"" && echo "✓ Repository found" || echo "✗ Repository not found"

# Push code
echo ""
echo "📤 Pushing code to GitHub..."
echo "   (You may be prompted for authentication)"
echo ""

git branch -M main
git push -u origin main

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Successfully pushed to GitHub!"
    echo "   Repository: https://github.com/August127/signal-dashboard-"
    echo ""
    echo "🎉 Next: Deploy to Render"
    echo "   1. Go to https://dashboard.render.com"
    echo "   2. New Web Service → Connect GitHub"
    echo "   3. Select August127/signal-dashboard-"
else
    echo ""
    echo "❌ Push failed. Try:"
    echo "   1. gh auth login"
    echo "   2. Enter your GitHub credentials"
    echo "   3. Run: git push -u origin main"
fi
