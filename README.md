# 🪐 Scientia OS

**A premium, student-first Linux distribution engineered for uninterrupted full-stack development and system security analysis.**

---

## 🎯 The Vision
Setting up a development environment shouldn't be the hardest part of a computer science degree. **Scientia OS** eliminates the traditional setup barrier. Built on a minimal, highly optimized Ubuntu core, it delivers a robust, pre-configured environment out of the box so students can focus entirely on writing logic, building systems, and pushing boundaries.

---

## ✨ Core Architecture & Features

### 📦 Dynamic Course Packs
During installation, users select their focus area. The custom Calamares installer dynamically injects industry-standard tools directly into the filesystem:
* **Full-Stack Computer Science:** Pre-loaded with Python, Java (JDK), MongoDB, Docker, Git, and build tools.
* **Cybersecurity & System Testing:** Pre-loaded with Wireshark, Nmap, SQLmap, and Dirb for vulnerability assessment.
* **Engineering & Architecture:** Pre-loaded with FreeCAD and Octave.

### 🧭 The Scientia Hub
An exclusive, interactive onboarding application built with Python, GTK4, and Libadwaita. It launches on first boot to guide users through the OS vision, feature sets, and a comprehensive offline system documentation viewer.

### 🎨 Premium UI Integration
* **Custom Plymouth Boot Splash:** A sleek, dark-themed animation calculating dynamic screen-centering for a flawless boot experience.
* **Wayland/GNOME Foundation:** A meticulously designed interface prioritizing responsive, high-end aesthetics over generic layouts.

---

## 🛠️ Repository Structure
This repository contains the custom source code and configurations used to generate the final ISO:
* `/source-code/scientia-hub/` - The Python/GTK4 source code for the interactive desktop Hub.
* `/source-code/calamares/` - Custom UI branding, module configurations, and Course Pack YAML logic.
* `/source-code/plymouth/` - The custom boot animation scripts.

---

## 🚀 Building the ISO
To compile Scientia OS from scratch on an Ubuntu-based host machine:

1. Clone this repository.
2. Prepare a minimal Ubuntu chroot environment.
3. Inject the configuration files from `/source-code` into their respective paths.
4. Compress the root filesystem: `sudo mksquashfs chroot image/casper/filesystem.squashfs -comp xz`
5. Generate the bootable ISO: `sudo grub-mkrescue -o scientia-os-1.0.iso image/`

---
*Scientia OS — Built by developers, for students.*

