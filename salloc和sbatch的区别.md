`salloc` 和 `sbatch` 的核心区别在于：**资源分配的方式（交互式 vs 批处理）**、以及**你如何在拿到资源后启动程序**。

## 1) `sbatch`：提交“批处理作业脚本”，Slurm 之后自动运行
- 你写一个脚本（含 `#SBATCH ...` 资源请求 + 要执行的命令）。
- 用 `sbatch script.sbatch` 提交后就返回到命令行。
- 作业进入队列：资源一旦满足，Slurm **自动在计算节点上执行脚本**。
- 标准输出/错误通常写入日志文件（`--output/--error`）。

适用场景：
- 正式训练、长任务、无人值守运行
- 希望可复现（脚本记录了资源与命令）
- 需要排队即可，开始时间不确定也无所谓

常用命令：
```bash
sbatch train.sbatch
squeue -u $USER
scancel <jobid>
```

## 2) `salloc`：先“交互式申请资源”，拿到后你自己在里面运行命令
- 你执行 `salloc ...` 申请资源。
- **资源到位后**，Slurm 给你一个“已分配的交互会话”（一个 allocation）。
- 之后你需要在这个 allocation 里用 `srun ...` 启动任务，或在某些配置下直接在获得的 shell 中运行程序（更推荐用 `srun` 确保被 Slurm 追踪为 step）。

适用场景：
- 调试/交互式实验（想立刻在分配到的节点上试命令）
- 需要反复跑很多小命令、逐步排查环境问题
- 需要开交互工具（如在计算节点上做临时测试；Jupyter 也常用 allocation + 端口转发）

示例：
```bash
salloc -p debug --cpus-per-task=4 --mem=8G --gres=gpu:1 -t 00:30:00
# 资源分到后：
srun python train.py
# 结束后退出：
exit
```

## 3) 一句话对比
- **`sbatch`**：把“要做什么 + 要多少资源”写进脚本，提交后让 Slurm 到点自动跑（非交互）。
- **`salloc`**：先拿到一块资源使用权，再由你交互式地在这块资源里运行命令（通常配合 `srun`）。