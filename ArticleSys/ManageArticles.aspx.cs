using System;
using System.Linq;
using System.Text;
using System.Web.Services;
using System.Web;
using System.IO;
using ArticleSys.Model;

namespace ArticleSys
{
    public partial class ManageArticles : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsLoggedIn())
            {
                Response.Redirect("~/Login.aspx");
            }
        }

        private bool IsLoggedIn()
        {
            return HttpContext.Current.Session["UserId"] != null;
        }

        [WebMethod]
        public static string GetArticles(int pageIndex)
        {
            const int pageSize = 8;
            using (var context = new ArticleDBEntities())
            {
                try
                {
                    int userId = HttpContext.Current.Session["UserId"] != null ? Convert.ToInt32(HttpContext.Current.Session["UserId"]) : 0;
                    bool isAdmin = HttpContext.Current.Session["IsAdmin"] != null && Convert.ToBoolean(HttpContext.Current.Session["IsAdmin"]);

                    var query = isAdmin
                        ? context.Articles
                        : context.Articles.Where(a => a.UserId == userId);

                    int totalArticles = query.Count();
                    if (totalArticles == 0) return "<div class='alert alert-info'>暂无文章</div>";

                    int totalPages = (int)Math.Ceiling((double)totalArticles / pageSize);

                    // 页码边界检查
                    pageIndex = Math.Max(1, Math.Min(pageIndex, totalPages));

                    var articles = query
                        .OrderByDescending(a => a.PublishDate)
                        .Skip((pageIndex - 1) * pageSize)
                        .Take(pageSize)
                        .ToList();

                    StringBuilder html = new StringBuilder();

                    // 生成文章表格
                    html.Append("<div class='table-responsive'>");
                    html.Append("<table class='table table-bordered table-hover'>");
                    html.Append("<thead class='thead-light'><tr>");
                    html.Append("<th>文章ID</th><th>标题</th><th>发布日期</th><th>作者</th><th>分类</th><th>操作</th>");
                    html.Append("</tr></thead><tbody>");

                    foreach (var article in articles)
                    {
                        string publishDate = article.PublishDate?.ToString("yyyy-MM-dd HH:mm") ?? "无日期";
                        string author = article.Users?.Username ?? "匿名";
                        string category = article.Categories?.CategoryName ?? "未分类";

                        html.Append("<tr>");
                        html.Append($"<td>{article.Id}</td>");
                        html.Append($"<td>{HttpUtility.HtmlEncode(article.Title)}</td>");
                        html.Append($"<td>{publishDate}</td>");
                        html.Append($"<td>{author}</td>");
                        html.Append($"<td>{category}</td>");
                        html.Append($"<td nowrap>");
                        html.Append($"<button class='btn btn-warning btn-sm mx-1' onclick='editArticle({article.Id})'>修改</button>");
                        html.Append($"<button class='btn btn-danger btn-sm mx-1' onclick='deleteArticle({article.Id})'>删除</button>");
                        html.Append("</td></tr>");
                    }

                    html.Append("</tbody></table></div>");

                    // 生成智能分页（最多显示7个页码）
                    html.Append("<nav aria-label='Page navigation'>");
                    html.Append("<ul class='pagination justify-content-center flex-wrap'>");

                    // 上一页
                    html.Append(pageIndex > 1
                        ? $"<li class='page-item'><a class='page-link' href='#' data-page='{pageIndex - 1}'>上一页</a></li>"
                        : "<li class='page-item disabled'><a class='page-link' href='#'>上一页</a></li>");

                    // 起始页码
                    int startPage = Math.Max(1, pageIndex - 3);
                    int endPage = Math.Min(totalPages, pageIndex + 3);

                    // 显示前导省略号
                    if (startPage > 1)
                    {
                        html.Append("<li class='page-item disabled'><a class='page-link' href='#'>...</a></li>");
                    }

                    // 页码按钮
                    for (int i = startPage; i <= endPage; i++)
                    {
                        string active = i == pageIndex ? "active" : "";
                        html.Append($"<li class='page-item {active}'><a class='page-link' href='#' data-page='{i}'>{i}</a></li>");
                    }

                    // 显示后导省略号
                    if (endPage < totalPages)
                    {
                        html.Append("<li class='page-item disabled'><a class='page-link' href='#'>...</a></li>");
                    }

                    // 下一页
                    html.Append(pageIndex < totalPages
                        ? $"<li class='page-item'><a class='page-link' href='#' data-page='{pageIndex + 1}'>下一页</a></li>"
                        : "<li class='page-item disabled'><a class='page-link' href='#'>下一页</a></li>");

                    // 页码统计
                    html.Append($"<li class='page-item disabled'><a class='page-link' href='#'>{pageIndex}/{totalPages}</a></li>");

                    html.Append("</ul></nav>");

                    return html.ToString();
                }
                catch (Exception ex)
                {
                    System.Diagnostics.Debug.WriteLine($"获取文章失败: {ex}");
                    return "<div class='alert alert-danger'>加载文章失败，请稍后重试</div>";
                }
            }
        }

        [WebMethod]
        public static string DeleteArticle(int articleId)
        {
            using (var context = new ArticleDBEntities())
            {
                try
                {
                    int userId = HttpContext.Current.Session["UserId"] != null ? Convert.ToInt32(HttpContext.Current.Session["UserId"]) : 0;
                    bool isAdmin = HttpContext.Current.Session["IsAdmin"] != null && Convert.ToBoolean(HttpContext.Current.Session["IsAdmin"]);

                    Articles articleToDelete;

                    if (isAdmin)
                    {
                        articleToDelete = context.Articles.FirstOrDefault(a => a.Id == articleId);
                    }
                    else
                    {
                        articleToDelete = context.Articles.FirstOrDefault(a => a.Id == articleId && a.UserId == userId);
                    }

                    if (articleToDelete == null)
                    {
                        return "文章不存在或您没有权限删除此文章。";
                    }

                    // 删除物理文件
                    DeletePhysicalFile(articleToDelete.AttachmentPath);
                    DeletePhysicalFile(articleToDelete.CoverImage);

                    // 删除数据库记录
                    context.Articles.Remove(articleToDelete);
                    context.SaveChanges();

                    return "Success";
                }
                catch (Exception ex)
                {
                    // 记录日志
                    System.Diagnostics.Debug.WriteLine($"删除文章时发生错误: {ex}");
                    return "删除操作失败，请稍后重试。";
                }
            }
        }

        private static void DeletePhysicalFile(string filePath)
        {
            if (!string.IsNullOrEmpty(filePath))
            {
                try
                {
                    string physicalPath = HttpContext.Current.Server.MapPath(filePath);
                    if (File.Exists(physicalPath))
                    {
                        File.Delete(physicalPath);
                    }
                }
                catch (Exception ex)
                {
                    // 记录文件删除错误但继续执行
                    System.Diagnostics.Debug.WriteLine($"删除文件失败: {ex}");
                }
            }
        }
    }
}
