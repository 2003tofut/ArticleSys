using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Web;
using System.Web.Services;
using ArticleSys.Model;

namespace ArticleSys.Master
{
    public partial class PublishArticle : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (Session["Username"] == null)
            {
                Response.Redirect("~/Login.aspx");
            }
        }

        // 动态获取文章类别
        [WebMethod]
        public static object GetCategories()
        {
            using (var context = new ArticleDBEntities())
            {
                var categories = context.Categories
                    .Select(c => new { c.Id, c.CategoryName })
                    .ToList();
                return categories;
            }
        }

        // 下载图片并保存到本地的方法
        private string DownloadAndSaveImage(string imageUrl)
        {
            try
            {
                // 生成存储路径，模仿 FileUploadHandler.ashx.cs 的逻辑
                string yearMonth = DateTime.Now.ToString("yyyyMM");
                string saveDirectory = $"/Uploads/{yearMonth}/";
                string physicalDirectory = Server.MapPath(saveDirectory);

                // 创建目录（如果不存在）
                if (!Directory.Exists(physicalDirectory))
                {
                    Directory.CreateDirectory(physicalDirectory);
                }

                // 生成唯一文件名，假设图片为 jpg 格式
                string fileName = $"{Guid.NewGuid():N}_cover.jpg";
                string savePath = Path.Combine(saveDirectory, fileName).Replace("\\", "/");
                string physicalPath = Path.Combine(physicalDirectory, fileName);

                // 下载图片
                using (WebClient client = new WebClient())
                {
                    client.DownloadFile(imageUrl, physicalPath);
                }

                return savePath; // 返回本地路径，例如 "/Uploads/202312/e9a4b0c1..._cover.jpg"
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"下载图片失败: {ex}");
                return null;
            }
        }

        // 发布文章方法，处理 AI 生成的封面图片
        [WebMethod]
        public static object PublishArticleMethod(string title, string content, int categoryId, string attachment, string coverImage)
        {
            if (HttpContext.Current.Session["UserId"] == null)
            {
                return new { status = "error", message = "用户未登录，请登录后再试。" };
            }

            int userId = Convert.ToInt32(HttpContext.Current.Session["UserId"]);

            // 如果 coverImage 是 AI 生成的 URL（以 "http" 开头），下载并保存到本地
            if (!string.IsNullOrEmpty(coverImage) && coverImage.StartsWith("http"))
            {
                PublishArticle page = new PublishArticle();
                string localPath = page.DownloadAndSaveImage(coverImage);
                if (localPath != null)
                {
                    coverImage = localPath; // 使用本地路径替换 URL
                }
                else
                {
                    return new { status = "error", message = "保存封面图片失败。" };
                }
            }

            using (var context = new ArticleDBEntities())
            {
                try
                {
                    var newArticle = new Articles
                    {
                        Title = title,
                        Content = content,
                        PublishDate = DateTime.Now,
                        UserId = userId,
                        CategoryId = categoryId,
                        AttachmentPath = attachment,
                        CoverImage = coverImage // 保存本地路径
                    };
                    context.Articles.Add(newArticle);
                    context.SaveChanges();

                    return new { status = "success", message = "文章发布成功！", redirectUrl = "Default.aspx" };
                }
                catch (Exception ex)
                {
                    return new { status = "error", message = "发布文章时出现错误：" + ex.Message };
                }
            }
        }
    }
}