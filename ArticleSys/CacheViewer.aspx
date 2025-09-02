<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="CacheViewer.aspx.cs" Inherits="ArticleSys.CacheViewer" %>

<!DOCTYPE html>
<html>
<head runat="server">
    <meta charset="utf-8" />
    <title>缓存查看器</title>
    <style>
        body { font-family: Arial; margin: 20px; }
        h2 { margin-bottom: 20px; }

        .cache-section {
            margin-bottom: 30px;
        }
        .cache-section h3 {
            margin-bottom: 10px;
            border-bottom: 1px solid #ccc;
            padding-bottom: 4px;
        }

        .cache-item { 
            margin-bottom: 10px; 
            border: 1px solid #ccc; 
            padding: 8px; 
            border-radius: 4px; 
            background: #fdfdfd;
        }
        .key { font-weight: bold; color: #333; }
        .type-label { 
            display: inline-block; 
            margin-left: 8px; 
            font-size: 0.9em; 
            color: #fff; 
            background-color: #666; 
            border-radius: 3px; 
            padding: 2px 6px;
        }
        .type-label.chat { background-color: #0d6efd; }      /* 蓝色：聊天 */
        .type-label.image { background-color: #198754; }     /* 绿色：图片 */

        .value { 
            margin-top: 5px; 
            white-space: pre-wrap; 
            background: #f9f9f9; 
            padding: 5px; 
            border-radius: 3px; 
            font-size: 0.95em;
            color: #555;
        }
    </style>
    <!-- 引入 jQuery -->
    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
</head>
<body>
    <h2>AI 缓存查看器</h2>

    <!-- 聊天缓存区 -->
    <div class="cache-section">
        <h3>🗨️ 聊天缓存 (chat_*)</h3>
        <!-- 由 JavaScript 动态往这里插入 chat 项目 -->
        <div id="chatCacheContainer"></div>
        <div id="chatEmptyMsg" style="color:#888;font-style:italic; display:none;">
            当前没有任何聊天缓存。
        </div>
    </div>

    <!-- 图片缓存区 -->
    <div class="cache-section">
        <h3>🖼️ 图片缓存 (image_*)</h3>
        <!-- 由 JavaScript 动态往这里插入 image 项目 -->
        <div id="imageCacheContainer"></div>
        <div id="imageEmptyMsg" style="color:#888;font-style:italic; display:none;">
            当前没有任何图片缓存。
        </div>
    </div>

    <script>
        // 将缓存数据渲染到页面
        function renderCache(data) {
            // data = { chatItems: [ {Key,Value}, ... ], imageItems: [ ... ] }

            // 1) 渲染 chat 缓存
            var chatContainer = $('#chatCacheContainer');
            chatContainer.empty();
            if (data.chatItems && data.chatItems.length) {
                $('#chatEmptyMsg').hide();
                data.chatItems.forEach(function(item) {
                    var html = ''
                        + '<div class="cache-item">'
                        +   '<div class="key">' + escapeHtml(item.Key)
                        +     '<span class="type-label chat">Chat</span>'
                        +   '</div>'
                        +   '<div class="value">' + escapeHtml(item.Value) + '</div>'
                        + '</div>';
                    chatContainer.append(html);
                });
            } else {
                $('#chatEmptyMsg').show();
            }

            // 2) 渲染 image 缓存
            var imageContainer = $('#imageCacheContainer');
            imageContainer.empty();
            if (data.imageItems && data.imageItems.length) {
                $('#imageEmptyMsg').hide();
                data.imageItems.forEach(function(item) {
                    var html = ''
                        + '<div class="cache-item">'
                        +   '<div class="key">' + escapeHtml(item.Key)
                        +     '<span class="type-label image">Image</span>'
                        +   '</div>'
                        +   '<div class="value">' + escapeHtml(item.Value) + '</div>'
                        + '</div>';
                    imageContainer.append(html);
                });
            } else {
                $('#imageEmptyMsg').show();
            }
        }

        // HTML 转义，防止 XSS
        function escapeHtml(text) {
            if (text == null) return '';
            return text
                .replace(/&/g, "&amp;")
                .replace(/</g, "&lt;")
                .replace(/>/g, "&gt;")
                .replace(/"/g, "&quot;")
                .replace(/'/g, "&#039;");
        }

        // 调用后端 CacheDataHandler.ashx，获取最新的缓存 JSON 并渲染
        function fetchAndRenderCache() {
            $.ajax({
                url: '/CacheDataHandler.ashx',  // 请确认处理器路径是否正确
                method: 'GET',
                dataType: 'json',
                success: function(res) {
                    // 如果后端返回 { chatItems: [...], imageItems: [...] }
                    if (res) {
                        renderCache(res);
                    }
                },
                error: function(xhr, status, err) {
                    console.error('无法获取缓存数据：', err);
                }
            });
        }

        $(function() {
            // 页面加载时马上获取一次
            fetchAndRenderCache();

            // 每隔 5 秒自动刷新一次
            setInterval(fetchAndRenderCache, 5000);
        });
    </script>
</body>
</html>
