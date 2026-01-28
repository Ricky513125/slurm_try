下面给你一套**完全不依赖远程仓库**、只利用你们共享存储 `/mnt` 的最小流程：**Docker 镜像 → 离线 tar 包 → 在集群上转成 SIF → sbatch 运行**。

假设共享路径是：`/mnt/antihack/containers/`（你按实际路径改）。

---

## 1) 在有 Docker 的机器上：构建镜像并导出离线包到 `/mnt`
> 这台机器需要能访问 `/mnt`（例如 NFS 挂载），或者你后续把文件拷到集群的 `/mnt`。

### 1.1 准备 Dockerfile（示例）
目录 `myjob/`：

**Dockerfile**
```dockerfile
FROM pytorch/pytorch:2.3.1-cuda12.1-cudnn8-runtime
WORKDIR /workspace
COPY train.py /workspace/train.py
CMD ["python", "/workspace/train.py"]
```

**train.py（最小验证脚本）**
```python
import os, torch
print("CUDA_VISIBLE_DEVICES =", os.environ.get("CUDA_VISIBLE_DEVICES"))
print("torch.cuda.is_available =", torch.cuda.is_available())
if torch.cuda.is_available():
    print("torch sees", torch.cuda.device_count(), "GPUs")
    print("GPU0 =", torch.cuda.get_device_name(0))
```

### 1.2 构建并保存为 tar
```bash
cd myjob
docker build -t myjob:0.1 .

# 导出到共享存储（推荐放 containers 目录）
docker save myjob:0.1 -o /mnt/antihack/containers/myjob_0.1.tar
```

到这一步，你已经把镜像“塞进了一个离线 tar 文件”，不需要任何仓库。

---

## 2) 在集群（有 apptainer 的地方）：把 tar 转成 SIF
在登录节点执行（确保能读取 `/mnt/antihack/containers/myjob_0.1.tar`）：

```bash
apptainer build /mnt/antihack/containers/myjob_0.1.sif \
  docker-archive:///mnt/antihack/containers/myjob_0.1.tar
```

注意：
- `apptainer build` 在一些系统上可能需要 `sudo` 或 `--fakeroot`（取决于你们集群配置）。如果报权限相关错误，你可以试：
  - `apptainer build --fakeroot ...`（前提是管理员启用了 fakeroot）
  - 或请管理员在一台“构建机”上帮忙 build 一次，再把 `.sif` 放到 `/mnt` 共享即可。
- 一旦 `.sif` 在 `/mnt` 上生成，**所有计算节点都能直接用**（这是最推荐的分发方式）。

---

## 3) 用 sbatch 在容器里跑（最小例子）
新建 `run_container.sbatch`：

```bash
#!/bin/bash
#SBATCH --job-name=myjob
#SBATCH --partition=debug
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --gres=gpu:1
#SBATCH --time=00:05:00
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

set -euo pipefail
mkdir -p logs

SIF=/mnt/antihack/containers/myjob_0.1.sif

# 把你提交作业时的当前目录挂到容器 /workspace，方便你放训练代码/配置
apptainer exec --nv \
  --bind "$PWD:/workspace" \
  "$SIF" \
  python /workspace/train.py
```

提交：
```bash
sbatch run_container.sbatch
```

看日志：
```bash
cat logs/myjob_<jobid>.out
```

---

## 4) 以后怎么“更新环境/代码”最省事？
- **代码经常变**：不必每次重做镜像。把代码放在共享盘或你的项目目录里，`--bind` 挂进去即可（上面就是这种方式）。
- **依赖经常变**：改 Dockerfile → 重新 `docker build` → `docker save` 覆盖 tar → 重新 `apptainer build` 生成新的 sif（建议版本化命名：`myjob_0.2.sif`）。

如果你把 `/mnt` 下的真实共享目录结构（例如 `/mnt/share` 还是 `/mnt/antihack`）和你们 GPU 的标准申请写法（`--gres=gpu:1` 还是 `--gres=gpu:h100:1`）发我，我可以把 sbatch 模板改成你们环境“直接复制就能跑”的版本。