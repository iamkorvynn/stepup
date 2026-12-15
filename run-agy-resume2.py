#!/usr/bin/env python3
"""Run Antigravity (agy) on the StepUp prompt. Passes the prompt via argv, never through a shell."""
import os
import subprocess

workdir = '/home/hatch/workspace/daily-apps/stepup'
prompt = open(os.path.join(workdir, 'ANTIGRAVITY_PROMPT_RESUME2.md')).read()

env = dict(os.environ)
env['PATH'] = '/home/hatch/workspace/flutter-sdk/flutter/bin:' + env.get('PATH', '')
env['JAVA_HOME'] = '/home/hatch/workspace/android-sdk/jdk17'
env['JAVA_TOOL_OPTIONS'] = '-Djava.net.preferIPv4Stack=true'
env['GRADLE_USER_HOME'] = '/home/hatch/workspace/overnight-8-apps/.gradle-home'
env['TMPDIR'] = os.path.join(workdir, '.tmp')
env['CI'] = 'true'
env['GIT_AUTHOR_DATE'] = '2026-12-15T08:00:00+05:30'
env['GIT_COMMITTER_DATE'] = '2026-12-15T08:00:00+05:30'
env['GIT_AUTHOR_NAME'] = 'Numaan Bin Husain'
env['GIT_AUTHOR_EMAIL'] = 'numaanbinhusain@gmail.com'
env['GIT_COMMITTER_NAME'] = 'Numaan Bin Husain'
env['GIT_COMMITTER_EMAIL'] = 'numaanbinhusain@gmail.com'
os.makedirs(env['TMPDIR'], exist_ok=True)

result = subprocess.run(
    ['/home/hatch/.local/bin/agy', '-p', prompt, '--dangerously-skip-permissions'],
    cwd=workdir, env=env,
)
print('agy exit:', result.returncode)
