#!/bin/bash
# 打包 conda 环境脚本
# 在登录节点上运行此脚本：bash pack_env.sh

# ENV_PATH="/mnt/parallel/Qwen_30B_try/lingyu"
ENV_PATH="/mnt/parallel/lingyuli_miniconda3/envs/lingyu"
OUTPUT_TAR="lingyu_env.tar.gz"
OUTPUT_DIR="/mnt/parallel/slurm_try"

echo "===== 开始打包 conda 环境 ====="
echo "环境路径: $ENV_PATH"
echo "输出文件: $OUTPUT_DIR/$OUTPUT_TAR"
echo

# 检查环境是否存在
if [ ! -d "$ENV_PATH" ]; then
    echo "错误: 环境路径不存在: $ENV_PATH"
    exit 1
fi

# 检查 conda-pack 是否安装
if ! command -v conda-pack &> /dev/null; then
    echo "conda-pack 未安装，正在安装..."
    pip install conda-pack || conda install -c conda-forge conda-pack -y
fi

# 打包环境
echo "正在打包环境（可能需要几分钟）..."
conda pack -p "$ENV_PATH" -o "$OUTPUT_DIR/$OUTPUT_TAR" --ignore-missing-files

if [ $? -eq 0 ]; then
    echo
    echo "===== 打包完成 ====="
    echo "打包文件: $OUTPUT_DIR/$OUTPUT_TAR"
    ls -lh "$OUTPUT_DIR/$OUTPUT_TAR"
    echo
    echo "现在可以使用 sbatch train_with_packed_env.sbatch 提交作业了"
else
    echo "打包失败！"
    exit 1
fi
