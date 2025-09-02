// 文件名: FileUploadHandler.ashx.cs

using System;
using System.IO;
using System.Web;

namespace ArticleSys.Master
{
    public class FileUploadHandler : IHttpHandler
    {
        public void ProcessRequest(HttpContext context)
        {
            context.Response.ContentType = "application/json";

            try
            {
                if (context.Request.Files.Count == 0)
                {
                    context.Response.Write("{\"status\":\"error\", \"message\":\"未找到上传的文件。\"}");
                    return;
                }

                HttpPostedFile file = context.Request.Files[0];

                // 检查文件类型
                string[] allowedExtensions = { ".pdf", ".doc", ".docx", ".jpg", ".png" };
                string fileExt = Path.GetExtension(file.FileName).ToLower();
                if (Array.IndexOf(allowedExtensions, fileExt) == -1)
                {
                    context.Response.Write("{\"status\":\"error\", \"message\":\"不支持的文件格式。\"}");
                    return;
                }

                // 检查文件大小（2MB）
                if (file.ContentLength > 2 * 1024 * 1024)
                {
                    context.Response.Write("{\"status\":\"error\", \"message\":\"文件大小不能超过2MB。\"}");
                    return;
                }

                // 生成存储路径
                string yearMonth = DateTime.Now.ToString("yyyyMM");
                string saveDirectory = $"/Uploads/{yearMonth}/";
                string physicalDirectory = context.Server.MapPath(saveDirectory);

                // 创建目录（如果不存在）
                if (!Directory.Exists(physicalDirectory))
                {
                    Directory.CreateDirectory(physicalDirectory);
                }

                // --- 修改开始 ---
                // 1. 安全地获取原始文件名（例如："我的测试文件.docx"）
                string originalFileName = Path.GetFileName(file.FileName);

                // 2. 创建一个新的、唯一且可读的文件名 (格式：GUID_原始文件名.ext)
                //    例如："e9a4b0c1..._我的测试文件.docx"
                string finalFileName = $"{Guid.NewGuid():N}_{originalFileName}";
                // --- 修改结束 ---

                // 使用新的文件名组合最终路径
                string savePath = Path.Combine(saveDirectory, finalFileName).Replace("\\", "/");
                string physicalPath = Path.Combine(physicalDirectory, finalFileName);

                // 保存文件
                file.SaveAs(physicalPath);

                context.Response.Write($"{{\"status\":\"success\", \"filePath\":\"{savePath}\"}}");
            }
            catch (Exception ex)
            {
                // 记录错误日志
                System.Diagnostics.Debug.WriteLine($"文件上传失败: {ex}");

                context.Response.Write($"{{\"status\":\"error\", \"message\":\"文件上传失败：{ex.Message}\"}}");
            }
        }

        public bool IsReusable
        {
            get { return false; }
        }
    }
}