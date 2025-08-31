# Security Guidelines

## Overview

This document outlines security best practices for using and contributing to this API performance testing project.

## Pre-Publication Security Checklist

Before making this repository public, ensure you have:

### ✅ Environment Variables
- [ ] Created `.env.example` with placeholder values
- [ ] Added `.env` to `.gitignore`
- [ ] Removed any hardcoded API URLs from test files
- [ ] Removed any hardcoded passwords or tokens
- [ ] Verified no real API endpoints are in the code

### ✅ Credentials Management
- [ ] No API keys or tokens committed to version control
- [ ] No database passwords in docker-compose.yml
- [ ] No hardcoded authentication credentials anywhere
- [ ] All sensitive data moved to environment variables

### ✅ File Protection
- [ ] `.gitignore` includes all sensitive file patterns
- [ ] `results/` directory is git-ignored
- [ ] Log files are git-ignored
- [ ] Backup files are git-ignored

### ✅ Documentation
- [ ] README explains how to configure environment variables
- [ ] Security guidelines are documented
- [ ] Example configurations use placeholder values
- [ ] No real company-specific information in docs

## Runtime Security Best Practices

### Environment Configuration

1. **Use Strong Passwords**:
   ```bash
   # Generate secure passwords
   openssl rand -base64 32
   ```

2. **Validate Environment Variables**:
   ```bash
   # Always run validation before tests
   ./validate-config.sh
   ```

3. **Secure File Permissions**:
   ```bash
   chmod 600 .env  # Only owner can read/write
   chmod +x *.sh   # Make scripts executable
   ```

### API Security

1. **API Token Management**:
   - Use dedicated testing tokens with minimal permissions
   - Rotate tokens regularly
   - Never use production tokens for testing
   - Consider using time-limited tokens

2. **Network Security**:
   - Test from secure networks
   - Use VPN for internal API testing
   - Monitor for unusual traffic patterns
   - Respect API rate limits

3. **Data Protection**:
   - Avoid testing with real user data
   - Use synthetic or anonymized test data
   - Clean up test results containing sensitive data
   - Monitor what data is logged

### Docker Security

1. **Image Security**:
   ```bash
   # Use specific image versions
   # Avoid 'latest' tags in production
   docker-compose pull  # Update to latest secure versions
   ```

2. **Network Isolation**:
   - Tests run in isolated Docker network
   - No unnecessary port exposure
   - Services communicate via internal network

3. **Volume Security**:
   - Data volumes are isolated
   - No host path mounts of sensitive directories

## Incident Response

### If Credentials Are Compromised

1. **Immediate Actions**:
   - Revoke compromised API tokens
   - Change database passwords
   - Remove sensitive data from git history if needed

2. **Git History Cleanup** (if needed):
   ```bash
   # Remove sensitive files from git history
   git filter-branch --force --index-filter \
   'git rm --cached --ignore-unmatch .env' \
   --prune-empty --tag-name-filter cat -- --all
   
   # Force push to remote (dangerous - use with caution)
   git push origin --force --all
   ```

3. **Notification**:
   - Inform team members
   - Update security documentation
   - Review access logs

### Monitoring and Auditing

1. **Regular Security Reviews**:
   - Review environment configurations monthly
   - Audit API token usage
   - Check for any hardcoded secrets

2. **Access Control**:
   - Limit repository access to necessary team members
   - Use branch protection rules
   - Require reviews for security-sensitive changes

## Contribution Security Guidelines

### For Contributors

1. **Before Committing**:
   - Run `git diff` to review changes
   - Never commit `.env` files
   - Use placeholder values in examples
   - Test with your own non-production endpoints

2. **Code Review Checklist**:
   - [ ] No hardcoded credentials
   - [ ] No real API endpoints
   - [ ] Environment variables used properly
   - [ ] Documentation updated appropriately

3. **Pull Request Guidelines**:
   - Describe security implications of changes
   - Include testing steps
   - Verify no sensitive data in commits

### Security-Sensitive Files

Pay special attention to these files:
- `.env.example` - Should contain only placeholders
- `docker-compose.yml` - Should use environment variables
- `tests/*.js` - Should not contain real API endpoints
- `README.md` - Should not contain sensitive examples

## Reporting Security Issues

If you discover a security vulnerability:

1. **Do NOT create a public issue**
2. Email security concerns to: [your-security-email]
3. Include:
   - Description of the vulnerability
   - Steps to reproduce
   - Potential impact
   - Suggested fixes (if any)

## Security Tools and Automation

### Recommended Tools

1. **Git Hooks**:
   ```bash
   # Pre-commit hook to check for secrets
   echo '#!/bin/bash
   if git diff --cached --name-only | grep -E "\.(js|yml|yaml|env)$" | xargs grep -l "password\|token\|secret\|key" 2>/dev/null; then
     echo "❌ Potential secrets detected. Please review your changes."
     exit 1
   fi' > .git/hooks/pre-commit
   chmod +x .git/hooks/pre-commit
   ```

2. **Secret Scanning**:
   - Use GitHub's secret scanning features
   - Consider tools like `git-secrets` or `detect-secrets`
   - Regular automated scans of the repository

3. **Dependency Security**:
   ```bash
   # Check for known vulnerabilities in Docker images
   docker scan grafana/k6:latest
   docker scan grafana/grafana:latest
   docker scan influxdb:1.8
   ```

## Compliance Considerations

Depending on your organization, consider:

- **GDPR**: If testing with EU user data
- **PCI DSS**: If testing payment-related APIs
- **HIPAA**: If testing healthcare-related APIs
- **SOX**: If testing financial systems

Always consult with your legal and compliance teams before conducting performance tests on production-like systems.

---

**Remember**: Security is everyone's responsibility. When in doubt, err on the side of caution.

For questions about these security guidelines, please contact the project maintainers.
