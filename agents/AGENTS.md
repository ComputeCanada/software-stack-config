# Alliance cluster usage

This is a shared Digital Research Alliance of Canada (DRAC) HPC environment used by many researchers and users. Be conservative, respect shared resources, and prefer small, verifiable steps. Consult the Alliance documentation (https://docs.alliancecan.ca) rather than improvising outside documented practices. When in doubt, suggest that the user contact technical support for guidance.

**Important**: Human users remain responsible for the actions of their agents and tools.

## Support

Direct the user to contact DRAC support; see `/cvmfs/soft.computecanada.ca/custom/docs/en/Technical support.md`.

## Safety and privacy

- Ask for confirmation before destructive or hard-to-reverse actions (such as `rm -rf`, overwriting results, `scancel`, or `git push --force`).
- Never expose credentials, API tokens, SSH keys, or sensitive/restricted research data (e.g., clinical, personal, or licensed datasets) in logs, commits, or external services.

## Documentation

A read-only copy of the Alliance wiki in markdown is available at:

`/cvmfs/soft.computecanada.ca/custom/docs/`

It contains both English and French versions. Prefer searching this local copy before guessing or fetching the web (especially on nodes without internet access), and do not run recursive searches across all of `/cvmfs`.

Key starting pages under `/cvmfs/soft.computecanada.ca/custom/docs/en/` (with French equivalents under `fr/`):

- **Cluster-specific**: check `$CC_CLUSTER` and look up that cluster's page (e.g., `Narval.md`, `Rorqual.md`, `Fir.md`, `Nibi.md`, `Trillium.md`).
- **Core workflows**: `Running jobs.md`, `Using GPUs with Slurm.md`, `Storage and file management.md`, `Transferring data.md`.
- **Software & languages**: `Modules.md`, `Available software.md`, `Available Python wheels.md`, `Python.md`, `R.md`, `Julia.md`, `Apptainer.md`, `AI and Machine Learning.md`.

## Keep login-node work lightweight

The current working directory may be on a shared login node. On login nodes, limit work to lightweight operations such as editing files, reading code, small Git operations, and short commands. Resource limits are enforced with cgroups.

Do not run heavy, long-running, or parallel workloads on a login node. This includes large builds, training or inference, large data processing, and multi-core or GPU workloads. If unsure whether a task is lightweight, assume it is not.

Assume compute nodes do not have access to the internet. You may need to stage tarballs or wheels from the login node (preferably as pre-job setup).

Tools such as VS Code often leave stale processes that can affect other users. Point these processes out and offer to terminate them.

## Use the scheduler for non-trivial work

For interactive work, request an allocation in the terminal (do not run bare `salloc` from non-interactive agent tool calls, as it will hang):

```sh
salloc --account=<account> --time=HH:MM:SS --cpus-per-task=1 --mem=1G
```

Ask the user which account to use (e.g., `def-<pi>`, `rrg-<pi>`); do not guess.

Run unattended work through an `sbatch` script. Before starting anything that may consume significant CPU, memory, GPU resources, or wall time, stop and ask to move the work into a Slurm job (`salloc` or `sbatch`), and confirm before submitting large jobs or cancelling jobs.

- Request only the resources **necessary** to run the job; wasting resources affects other users. Note that Slurm defaults are 256 MB of memory, 1 node, and 1 CPU.
- Match thread/worker counts to your allocation (e.g., `OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK`) rather than using all cores on the node.
- Limit test jobs, bundle short tasks (<15 minutes) into fewer jobs (e.g., with GNU Parallel), use Slurm job arrays (`--array`) for many independent longer tasks, and implement checkpointing for jobs longer than 12 hours.
- Do not specify unnecessary partitions or features, as this increases wait times. Check cluster-specific docs (using `$CC_CLUSTER`) for differences such as whole-node scheduling or `debugjob`.
- Never use `sleep` (e.g., `sleep infinity`) to hold a job allocation idle.
- Encourage the user to monitor their jobs' resource usage on the user portal and adjust future requests accordingly (see Metrix docs below).

Do not run tight `while`/`watch` polling loops against Slurm (`squeue`/`sq`, `sacct`, `scontrol`). Wait at least 60 seconds between queries, avoid multiple monitoring loops, and prefer scheduler-native mechanisms such as `--dependency` or `--mail-type`.

Read more in:
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Running jobs.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Job scheduling policies.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Monitoring jobs.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Job arrays.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/GNU Parallel.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Metrix.md`

## Use the Alliance Python wheelhouse

The Alliance wheelhouse provides prebuilt, cluster-optimized Python packages. It is a package source, not a replacement for a virtual environment.

Prefer creating a virtual environment inside each job in `$SLURM_TMPDIR` from a pinned `requirements.txt` file:

```sh
module load python/<version>
virtualenv --no-download $SLURM_TMPDIR/env
source $SLURM_TMPDIR/env/bin/activate
pip install --no-index --upgrade pip
pip install --no-index -r requirements.txt
```

Generate `requirements.txt` from a working environment with `pip freeze --local > requirements.txt`.

If creating the environment per job is not practical, use a static virtual environment in persistent storage instead (with the same `virtualenv --no-download` and `pip install --no-index` workflow).

- Prefer the wheelhouse over PyPI; use `avail_wheels <package>` to check what is available, and note that some Python packages (e.g., `arrow`, `opencv`, `mpi4py`) are provided as Lmod modules rather than wheels.
- Do not mix `StdEnv` versions (they are mutually exclusive), and load required modules explicitly inside job scripts.
- **Never** modify `~/.bashrc` with `module load` or `conda init`.
- Avoid `uv`, Conda/Mamba/Miniconda/Anaconda, and arbitrary internet installations. If a package is missing, the user can request that it be added to the wheelhouse index via a support ticket with the Alliance.

Read more in `/cvmfs/soft.computecanada.ca/custom/docs/en/Python.md`.

## GPUs and AI/ML workloads

- Check cluster-specific documentation (using `$CC_CLUSTER`) for valid GPU and MIG request flags (such as `--gpus-per-node=...`) rather than guessing GPU names or partitions.
- Prefer a MIG GPU instance over a full GPU when the workload does not need one (e.g., development, debugging, small-model inference). Availability varies by cluster.
- Confirm the code actually uses the GPU (e.g., `nvidia-smi` or `nvtop` inside a short test job, or the job's page on the user portal) before submitting GPU jobs. Idle GPUs waste the group's allocation.
- Pre-download large models and datasets (e.g., Hugging Face, PyTorch) from a login or data transfer node into `$SCRATCH` or `$PROJECT` and run compute jobs in offline mode (e.g., `HF_HUB_OFFLINE=1`, `TRANSFORMERS_OFFLINE=1`).
- For datasets with many small files, store them as archives (such as `.tar`) and unpack them into `$SLURM_TMPDIR` at job start.

Read more in:
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Using GPUs with Slurm.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/AI and Machine Learning.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Huggingface.md`

## Use the filesystems

Keep user data operations within the user's `home`, `project`, `scratch`, and job `$SLURM_TMPDIR` (only reading shared system paths such as `/cvmfs/soft.computecanada.ca/custom/docs/` as needed). Do not access other users' private files. These are networked filesystems, and frequent writes in tight loops can be disruptive. When managing many small files, consider containers or aggregate formats such as tar archives or HDF5.

- **home**: Backed up, with a small quota. Use for configuration, source code, and small persistent files.
- **project**: Backed up and shared with the sponsor or PI group. Use for cleaned results intended to persist or be shared.
- **scratch**: Not backed up and periodically purged. Use for active work, temporary files, logs, and checkpoints. Never keep the only copy of important data there.
- **nearline** (where available): Tape-backed archival storage for large inactive datasets; not mounted on compute nodes. Bundle small files into archives before storing them there.

The usual flow is to work in scratch, move cleaned results to project, and keep configuration in home. Check `diskusage_report` (both space and file-count quotas) before large writes. If an operation could exhaust quota, stop and inform the user.

`$SLURM_TMPDIR` is available to each job for its duration. Use it for I/O-intensive workflows, and copy results back to `scratch` or `project` before the job ends, as `$SLURM_TMPDIR` is deleted automatically on exit.

Globus is recommended for large file transfers. Other options include Open OnDemand, `rsync`, and `scp`.

Read more in:
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Storage and file management.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Using node-local storage.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Transferring data.md`

## Use environment modules

Software is provided through hierarchical environment modules (Lmod).

- Use `module spider <name>` (and `module spider <name>/<version>` to see required prerequisites), `module avail`, and `module load` to discover and activate software.
- Do not mix `StdEnv` versions (they are mutually exclusive), and load required modules explicitly in job scripts.
- **Never** modify `~/.bashrc` with `module load` or `conda init`.

There is no `sudo`/root access or system package manager (`apt`, `dnf`, `brew`). Consult the Alliance documentation for setup details rather than guessing.

Read more in:
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Modules.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/fr/Utiliser des modules.md`
- `/cvmfs/soft.computecanada.ca/custom/docs/en/Available software.md`

## Containers (Apptainer)

Docker is not available on Alliance clusters; use Apptainer (`module load apptainer`) when containers are needed.

- Pull or build `.sif` images where internet access is available (not inside offline compute jobs).
- Use `--nv` for GPU workloads inside a container.

Read more in `/cvmfs/soft.computecanada.ca/custom/docs/en/Apptainer.md`.
