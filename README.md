# 🚀 Windows 11 Debloat & Optimizer

**A PowerShell script to optimize Windows 11 performance, privacy, and usability by removing bloatware, disabling unnecessary services, and applying system tweaks.**

---

## 📌 Overview
This script is designed to **streamline Windows 11** by removing unnecessary applications, disabling resource-heavy services, and applying registry tweaks to improve **performance, privacy, and usability**. It is ideal for **power users, gamers, and IT professionals** who want a **lean, efficient, and distraction-free** Windows 11 experience.

---

## ✨ Features

### 🗑️ **Bloatware Removal**
- Uninstalls default apps such as:
  - OneNote
  - Bing apps
  - Paint 3D
  - Cortana
  - Skype
  - Xbox services
  - Other unnecessary pre-installed applications

### ⚙️ **Service & Task Optimization**
- Disables unnecessary background services:
  - Telemetry and diagnostics
  - Search indexing
  - Xbox-related services
  - Superfetch (SysMain)
  - Windows Tips & Tricks
- Stops scheduled tasks related to **feedback, updates, and unnecessary background processes**

### 🔒 **Privacy Enhancements**
- Disables telemetry and data collection
- Removes Bing integration from the Start Menu
- Disables Live Tiles and suggested content

### 🧹 **System Cleanup**
- Clears temporary files and caches
- Removes unnecessary system logs and dump files

### 🚫 **OneDrive & Cloud Services**
- Prevents OneDrive from auto-starting
- Disables OneDrive file syncing (optional)

### 🎨 **UI & UX Tweaks**
- Removes the **People icon** from the taskbar
- Disables **suggested content** in the Start Menu
- Applies registry tweaks for a **cleaner, more minimal interface**

### Extras you MIGHT find useful

- Gives Users pf the Script an Option to Replace Edge with a other Browser like Firefox, Floorp and Vivaldi
---

## 🎯 Why Use This Script?
This script is **tested and refined** to provide the following benefits:

✅ **Improved Performance** – Reduces CPU, RAM, and disk usage by disabling unnecessary processes.
✅ **Enhanced Privacy** – Minimizes data collection and telemetry.
✅ **Cleaner Interface** – Removes clutter and distractions from the UI.
✅ **Faster Boot Times** – Disables auto-starting apps and services.
✅ **Customizable** – Easily modify the script to suit your needs.

---

## 📜 Requirements
- **Windows 11** (Tested on versions 21H2, 22H2, 23H2,24H2.25H2 and 26H2! Powershell 5.1 or later** (Included by default in Windows 11 (I Recommend Powershell 7)
- **Administrator privileges** (Required to run the script)

---

## 🛠️ How to Use

### **Method 1: Clone & Run (Recommended)**
1. Open **PowerShell as Administrator**.
2. Clone the repository:
   ```powershell
   git clone https://github.com/Nyxthecoder/Windows11-Debloat-Optimizer-Fixed.git
   cd Windows11-Debloat-Optimizer-Fixed
   ./Windows11-Debloat-Optimizer-Fixed.ps1 

