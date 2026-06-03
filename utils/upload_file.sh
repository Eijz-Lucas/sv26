#!/bin/bash

# ==========================================
# 请在这里配置你的 FTP/SFTP 服务器信息
# ==========================================
HOST="10.20.26.66:21"  # 服务器地址
USER="student19"                 # 用户名
PASS="3a1ffbaa"                 # 密码
REMOTE_DIR="./"     # 远程目标目录              
# ==========================================

# 1. 检查参数
if [ "$#" -ne 1 ]; then
    echo "用法: $0 <filelist.f>"
    echo "示例: $0 my_list.f"
    exit 1
fi

FILELIST="$1"

if [ ! -f "$FILELIST" ]; then
    echo "❌ 错误: 找不到文件列表 '$FILELIST'!"
    exit 1
fi

# 2. 动态获取当前工程文件夹名称并设定远程目录
PROJECT_NAME=$(basename "$PWD")
REMOTE_DIR="${REMOTE_BASE_DIR%/}/${PROJECT_NAME}"

echo "📂 当前工程文件夹: $PROJECT_NAME"
echo "🌐 远程目标主目录: $REMOTE_DIR"
echo "正在解析路径列表并保留目录结构: $FILELIST ..."

# 3. 构建 lftp 命令
LFTP_CMDS=""
LFTP_CMDS+="mkdir -p \"${REMOTE_DIR}\""$'\n'
LFTP_CMDS+="cd \"${REMOTE_DIR}\""$'\n'

FILE_COUNT=0
DIR_COUNT=0
MISSING_COUNT=0

# 逐行读取 .f 文件
while IFS= read -r filepath || [ -n "$filepath" ]; do
    filepath=$(echo "$filepath" | tr -d '\r')
    
    if [ -z "$filepath" ]; then
        continue
    fi

    # 剔除路径开头的 './'，确保相对路径更加规范
    filepath="${filepath#./}"

    if [ -f "$filepath" ]; then
        # === 核心修改：处理普通文件的目录层级 ===
        
        # 获取该文件所在的目录 (例如 src/main/java)
        dir_name=$(dirname "$filepath")
        
        # 如果它不在根目录，则在远程先创建对应的目录结构
        if [ "$dir_name" != "." ]; then
            LFTP_CMDS+="mkdir -p \"${dir_name}\""$'\n'
        fi
        
        # 使用 -o 参数指定远程文件的具体路径，精准投放
        LFTP_CMDS+="put \"${filepath}\" -o \"${filepath}\""$'\n'
        ((FILE_COUNT++))

    elif [ -d "$filepath" ]; then
        # === 核心修改：处理文件夹的目录层级 ===
        
        # 先在远程创建好这个文件夹的路径
        LFTP_CMDS+="mkdir -p \"${filepath}\""$'\n'
        
        # mirror -R 默认行为有偏差，强制指定 <本地目录> <远程目录> 确保路径层级完美映射
        LFTP_CMDS+="mirror -R \"${filepath}\" \"${filepath}\""$'\n'
        ((DIR_COUNT++))
    else
        echo "⚠️ 警告: 路径 '$filepath' 不存在，已自动跳过。"
        ((MISSING_COUNT++))
    fi
done < "$FILELIST"

LFTP_CMDS+="bye"$'\n'
TOTAL_VALID=$((FILE_COUNT + DIR_COUNT))

# 4. 评估并执行传输
if [ "$TOTAL_VALID" -eq 0 ]; then
    echo "❌ 错误: 列表中没有找到任何有效的文件或文件夹可以传输。"
    exit 1
fi

echo "✅ 准备就绪！开始向 $HOST 镜像推送 $FILE_COUNT 个文件 和 $DIR_COUNT 个文件夹 (完全保持原有结构) ..."

# 执行 lftp
# 如果使用 SFTP，请改为 lftp -u "${USER}","${PASS}" sftp://"${HOST}"
lftp -u "${USER}","${PASS}" "${HOST}" <<EOF
$LFTP_CMDS
EOF

# 5. 检查最终结果
if [ $? -eq 0 ]; then
    echo "🎉 成功: 带目录结构批量传输完美完成！"
else
    echo "❌ 失败: 传输过程中出现网络或权限错误，请检查服务器配置。"
fi