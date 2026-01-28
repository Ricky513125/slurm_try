# 使用 conda-pack 打包环境并提交训练任务

## 快速开始

### 1. 打包环境（在登录节点执行）

```bash
cd /mnt/parallel/slurm_try
bash pack_env.sh
```

这会：
- 检查并安装 `conda-pack`（如果未安装）
- 打包环境 `/mnt/parallel/Qwen_30B_try/lingyu` 到 `lingyu_env.tar.gz`
- 输出文件保存在 `/mnt/parallel/slurm_try/lingyu_env.tar.gz`

**注意**：如果环境很大，打包可能需要几分钟到十几分钟。

### 2. 提交训练任务

```bash
cd /mnt/parallel/slurm_try
sbatch train_with_packed_env.sbatch
```

### 3. 查看任务状态

```bash
# 查看作业队列
squeue -u $USER

# 查看日志（JobID 替换为实际值）
tail -f logs/gemma_train_<JobID>.out
tail -f logs/gemma_train_<JobID>.err
```

---

## 脚本说明

### `pack_env.sh`
- **用途**：在登录节点打包 conda 环境
- **运行位置**：登录节点
- **输出**：`lingyu_env.tar.gz` 压缩包

### `train_with_packed_env.sbatch`
- **用途**：Slurm 作业脚本，在计算节点上解包环境并执行训练
- **资源申请**：
  - 1 个节点
  - 4 张 GPU
  - 32 CPU 核
  - 200GB 内存
  - 24 小时运行时间
- **工作流程**：
  1. 解压环境到 `$SLURM_TMPDIR/lingyu`（节点本地临时目录）
  2. 运行 `conda-unpack` 修复路径
  3. 验证环境
  4. 切换到工作目录执行训练

---

## 自定义配置

### 修改资源申请

编辑 `train_with_packed_env.sbatch`，调整以下参数：

```bash
#SBATCH --cpus-per-task=32      # CPU 核数
#SBATCH --mem=200G              # 内存大小
#SBATCH --gres=gpu:4            # GPU 数量（根据集群调整：可能是 gpu:h200:4）
#SBATCH --time=24:00:00         # 运行时间限制
```

### 修改训练命令

编辑 `train_with_packed_env.sbatch` 底部的训练命令部分：

```bash
"$SLURM_TMPDIR/$ENV_NAME/bin/accelerate" launch --num_processes=4 \
    Gemma/train_deepspeed.py \
    --config config.json \
    --ablation_config profile_and_context \
    --gpu_ids 4,5,6,7 \
    --output_dir Gemma/outputs/0127_Gemma_LovinkDialogue_profile_and_context_1900
```

### 关于 `--gpu_ids` 参数

**重要**：在 Slurm 环境中，`--gpu_ids 4,5,6,7` 可能不会按预期工作，因为：
- Slurm 会通过 `CUDA_VISIBLE_DEVICES` 环境变量控制可见的 GPU
- 如果申请了 4 张 GPU，通常 `CUDA_VISIBLE_DEVICES=0,1,2,3`（相对编号）

**建议**：
1. 如果 `train_deepspeed.py` 支持从环境变量读取 GPU，可以移除 `--gpu_ids` 参数
2. 或者修改为 `--gpu_ids 0,1,2,3`（使用相对编号）
3. 或者让脚本自动设置：`export CUDA_VISIBLE_DEVICES=0,1,2,3`

---

## 常见问题

### Q: 打包失败怎么办？
- 检查环境路径是否正确
- 尝试添加 `--ignore-missing-files` 选项（已在脚本中）
- 确保有足够的磁盘空间

### Q: 解压后环境无法使用？
- 确保运行了 `conda-unpack`（脚本已包含）
- 检查系统架构是否兼容（x86_64/arm64，glibc 版本）

### Q: GPU 不可见？
- 检查 `#SBATCH --gres=gpu:4` 是否正确
- 查看日志中的 `CUDA_VISIBLE_DEVICES` 值
- 确认节点上有足够的 GPU

### Q: 环境更新后需要重新打包吗？
- **是的**，每次安装/升级包后都需要重新运行 `pack_env.sh`

---

## 多节点训练（如果需要）

如果将来需要多节点训练，可以参考 `conda-pack.md` 中的多节点示例，使用 `srun` 在每个节点上解包环境。
