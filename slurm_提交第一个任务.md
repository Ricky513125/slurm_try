## 1) 完整 Hello World（可直接运行）
保存为：`hello_trainable.sbatch`

```bash
#!/bin/bash
#SBATCH --job-name=hello
#SBATCH --partition=debug

# ===== 资源申请（关键）=====
#SBATCH --nodes=1                 # 1台机器
#SBATCH --ntasks=1                # 1个进程（最简单训练通常就是单进程）
#SBATCH --cpus-per-task=4         # 给这个进程分配 4 个 CPU 核
#SBATCH --mem=8G                  # 分配 8GB 内存

# 如果你要测试GPU，把下面两行取消注释（并按你们集群的写法调整）
#SBATCH --gres=gpu:1              # 申请 1 张 GPU（如需型号: --gres=gpu:h100:1 / gpu:h200:1）
#SBATC#H --gpus-per-task=1        # 有些集群/版本用这个（两者通常择一，别同时乱用）

#SBATCH --time=00:05:00           # 最长运行 5 分钟

# ===== 日志输出 =====
#SBATCH --output=logs/%x_%j.out   # %x 作业名，%j JobID
#SBATCH --error=logs/%x_%j.err

set -euo pipefail

mkdir -p logs

echo "===== BASIC INFO ====="
echo "Date: $(date)"
echo "User: $USER"
echo "JobID: ${SLURM_JOB_ID}"
echo "NodeList: ${SLURM_NODELIST}"
echo "NumNodes: ${SLURM_JOB_NUM_NODES}"
echo "CPUs/Task: ${SLURM_CPUS_PER_TASK:-unknown}"
echo "CUDA_VISIBLE_DEVICES: ${CUDA_VISIBLE_DEVICES-<not set>}"
echo

echo "===== WHERE AM I RUNNING ====="
hostname
pwd
echo

echo "===== GPU CHECK (if GPU allocated) ====="
command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi || echo "nvidia-smi not found"
echo

echo "===== HELLO WORLD PAYLOAD ====="
python3 - <<'PY'
import os, socket
print("Hello Slurm from", socket.gethostname())
print("SLURM_JOB_ID =", os.environ.get("SLURM_JOB_ID"))
print("CUDA_VISIBLE_DEVICES =", os.environ.get("CUDA_VISIBLE_DEVICES"))
PY
```

提交运行：

```bash
sbatch hello_trainable.sbatch
```

查看日志（JobID 以实际为准）：

```bash
cat logs/hello_<jobid>.out
cat logs/hello_<jobid>.err
```

---

## 2) 如何把它扩展成“最简单训练脚本”
你只需要把上面脚本最后的 “HELLO WORLD PAYLOAD” 那段替换为你的训练命令，例如：

### (A) 直接跑单卡训练
```bash
python3 train.py --epochs 1 --batch-size 32
```

### (B) 如果你用容器（例如 apptainer）
把 payload 换成：

```bash
apptainer exec --nv /mnt/antihack/containers/pytorch.sif \
  python3 train.py --epochs 1 --batch-size 32
```

---

## 3) 一个最小训练脚本示例（可用来验证 GPU/CPU 都能跑）
保存为：`train.py`

```python
import os
import time

print("CUDA_VISIBLE_DEVICES:", os.environ.get("CUDA_VISIBLE_DEVICES"))

# 模拟训练：打印几个step
for step in range(5):
    print(f"step={step} running...")
    time.sleep(1)

print("done")
```

然后在 `.sbatch` 里执行：
```bash
python3 train.py
```

---

如果你告诉我你们集群 `--gres` 的标准写法（你前文有 `gpu:h200:2` / `gpu:2` 两种），我可以把模板里的 GPU 行改成你们环境“100%匹配”的那一种。