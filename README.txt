RemnantHunter - Advanced DFIR Script

remnanthunter.sh is a powerful Digital Forensics and Incident Response (DFIR) tool designed to detect advanced threat artifacts left behind by terminated processes. It identifies “ghost” or “zombie” remnants such as diskless implants, memory-only binaries, and stealth payloads — even after the process is gone.

Overview
RemnantHunter scans all currently running processes, takes a snapshot of critical artifacts (cwd, exe, environ, and fd/*), waits a short interval, and then checks for processes that have vanished. If their artifacts persist or hashes differ across forks, they are flagged as suspicious or malicious.

Features
- One-shot scan — no persistent monitoring required. 
- Detects zombie process artifacts left after process termination.
- Hashes and verifies key process structures: cwd, exe, environ, and file descriptors.  
- Fork drift detection — compares child and parent artifact integrity.
- Color-coded and tabular terminal output.  
- Logs all findings to remnanthunter.txt in the current directory.

Use Case
Ideal for incident response teams, threat hunters, and malware analysts responding to:
- Diskless dropper behavior.
- Inject-and-vanish techniques.
- Rootkit or APT-style forensics evasion.
- Memory-only persistence.

How to Use
1. Make the script executable: chmod +x remnanthunter.sh

2. Run the script: ./remnanthunter.sh [delay_in_seconds]

3. Review the results in:
   ./.snap_after_[DATE]

Example: ./remnanthunter.sh 3

Legal Disclaimer
This tool is provided for educational and legitimate security auditing purposes only.

Unauthorized access, scanning, or monitoring of systems you do not own or have explicit permission to assess may be illegal.

The authors and contributors of RemnantHunter are not liable for any misuse, damage, or legal issues arising from its deployment.

Always comply with your local laws and organizational policies.