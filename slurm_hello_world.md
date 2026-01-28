第一步先确认你“在 Slurm 里”，也就是：能看到分区/节点、并且自己有权限提交作业。

## 1) 第一步要做什么：先跑通 `srun hostname`
在登录节点（或你平时 ssh 上去的那台机器）执行：

```bash
sinfo
squeue -u $USER
```

接着提交一个最小交互作业（不需要写脚本）：

```bash
srun -p debug -n 1 hostname
```

你应该看到输出的是某个计算节点的主机名（例如 `aigc-id-h200-01`）。这一步跑通，说明：你提交作业/分区配置/基本调度是通的。

如果你需要 GPU，再验证一次 GPU 资源能否正确分配（可选）：

```bash
srun -p debug --gres=gpu:1 nvidia-smi -L
```

## 2) 最简单的 “Hello World”：用 `srun` 一行命令
```bash
srun -p debug -n 1 bash -lc 'echo "Hello Slurm from $(hostname), user=$USER"'
```

这就是最小“hello world 作业”。`srun` 会向 Slurm 申请资源并在分配到的节点上执行命令。

## 3) 最简单的 “Hello World”：用 `sbatch` 脚本（推荐的正式方式）
新建文件 `hello.sbatch`：

```bash
#!/bin/bash
#SBATCH -J hello
#SBATCH -p debug
#SBATCH -n 1
#SBATCH -t 00:01:00
#SBATCH -o hello_%j.out
#SBATCH -e hello_%j.err

echo "Hello Slurm"
echo "Running on: $(hostname)"
echo "JobID: $SLURM_JOB_ID"
```

提交：

```bash
sbatch hello.sbatch
```

查看队列：

```bash
squeue -u $USER
```

查看输出（把 `<jobid>` 换成实际 ID）：

```bash
cat hello_<jobid>.out
```

---

只要你能跑通上面第 1 步的 `srun hostname`，就算“快速上手”成功；之后再逐步加上 `--cpus-per-task`、`--mem`、`--gres=gpu:X` 等资源参数即可。


> sallow里面那不是还是srun吗？这不就是等于还是自动运行？比如我在python里设定一个断点，用srun我是可以实时调试的？

` salloc` 里面经常会配合 `srun`，但两者不是一回事：

- **`salloc` 做的事**：只负责“先把资源占下来”（拿到一个 allocation），**它本身不运行你的程序**。资源到手后，你想干什么、跑几次、开几个命令，都由你决定。
- **`srun` 做的事**：在某个资源范围内启动具体进程（Slurm 里叫 job step）。
  - 如果你**没有**先 `salloc`，直接 `srun ... cmd`：Slurm 会“临时给你申请资源 + 立刻跑这一个命令”，命令结束 job 也就结束了（一次性）。
  - 如果你**先** `salloc`，再 `srun ... cmd`：`srun` 会在你已经占好的资源里启动进程，你可以反复启动很多次。

所以 `salloc + srun` 并不等于“自动运行”，而是“先占坑，再手动跑”。

---

### 你问的调试：用 `srun` 能不能实时断点？
可以，但前提是你要**拿到交互式 TTY**，否则 `breakpoint()`/`pdb` 往往会卡住或不可用。做法是用 `--pty` 开交互：

#### 方式 A：一把梭（不先 salloc），直接交互调试
```bash
srun -p debug --gres=gpu:1 --cpus-per-task=4 --mem=8G -t 01:00:00 --pty bash -l
```
进入计算节点的交互 shell 后：
```bash
python -m pdb train.py
# 或者代码里写 breakpoint()
```

#### 方式 B：先 salloc 占资源（适合你要反复调试/多次运行）
```bash
salloc -p debug --gres=gpu:1 --cpus-per-task=4 --mem=8G -t 01:00:00
```
资源分到以后，在这个会话里开交互 step：
```bash
srun --pty bash -l
python -m pdb train.py
```
你还可以在同一个 allocation 里多次 `srun` 启动不同命令，而不用每次重新排队。

---

补充：`sbatch` 提交的批处理作业默认**没有交互终端**，不适合用 `pdb` 这种需要交互输入的断点调试；调试一般用 `srun --pty ...`（或 `salloc` 后再 `srun --pty`）。