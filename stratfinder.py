import os
import subprocess


def run_stratfinder(
        config_file: str,
        today_file: str,
        output_file: str,
        beta_file: str,
        yesterday_file: str | None = None,
        overlap_file: str | None = None,
        container_image: str = 'stratfinder:latest',
):
    pwd = os.getcwd()
    cmd = (
        'docker',  'run',
        # use the current user to get permissions right in the output folder
        '-u', f'{os.getuid()}:{os.getgid()}',
        '--rm', '-ti',
        '--workdir', '/data',
        '-v', f'{pwd}:/data',
        container_image,
        config_file,
        overlap_file or repr(''),
        today_file,
        output_file,
        beta_file,
        yesterday_file or repr(''),
        repr(''),
    )
    print(' '.join(cmd))
    result = subprocess.run(cmd, stdout=None, stderr=None)
    return result.returncode


def main() -> int:
    return run_stratfinder(
        config_file='stratfinder_settings_cl61.json',
        today_file='daily/20260316.nc',
        output_file='output/20260316_stratfinder.nc',
        beta_file='output/20260316_beta.nc',
    )


if __name__ == '__main__':
    raise SystemExit(main())
