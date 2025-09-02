using ArticleSys.Model;
using System;
using System.Linq;
using System.Text;
using System.Web;
using System.Web.Services;

namespace ArticleSys
{
    public partial class Favorite : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // 确保用户已登录
            if (Session["UserId"] == null)
            {
                Response.Redirect("~/Login.aspx");
                return;
            }
        }

        // 获取用户收藏的文章（包含分页）
        [WebMethod]
        public static string GetFavorites(int pageIndex)
        {
            int userId = Convert.ToInt32(HttpContext.Current.Session["UserId"]);
            int pageSize = 4;
            int offset = (pageIndex - 1) * pageSize;

            using (var db = new ArticleDBEntities())
            {
                // 查询当前页的数据
                var favoriteArticles = db.UserFavorites
                                         .Where(uf => uf.UserId == userId)
                                         .OrderByDescending(uf => uf.CreatedAt)
                                         .Skip(offset)
                                         .Take(pageSize)
                                         .Select(uf => new
                                         {
                                             uf.Articles.Id,
                                             uf.Articles.Title,
                                             uf.Articles.PublishDate,
                                             Author = uf.Articles.Users.Username,
                                             Category = uf.Articles.Categories.CategoryName,
                                             uf.CreatedAt
                                         })
                                         .ToList();

                StringBuilder html = new StringBuilder();

                // 生成收藏文章列表
                foreach (var article in favoriteArticles)
                {
                    string articleLink = $"<a href='Master/ArticleDetails.aspx?ArticleId={article.Id}'>{article.Title}</a>";
                    string createdAt = article.CreatedAt?.ToString("yyyy-MM-dd HH:mm:ss") ?? "未知时间";

                    html.AppendFormat(
                        "<div class='favorite-item' id='favorite-item-{4}'>" +
                        "<div class='title'>{0}</div>" +
                        "<div class='author'>作者: {1}</div>" +
                        "<div class='category'>分类: {2}</div>" +
                        "<div class='created-at'>收藏时间: {3}</div>" +
                        "<div class='remove btn btn-danger btn-sm' onclick='removeFavorite({4})'>取消收藏</div>" +
                        "</div>",
                        articleLink, article.Author, article.Category, createdAt, article.Id
                    );
                }

                // 获取总收藏数，以便计算分页
                int totalFavorites = db.UserFavorites.Count(uf => uf.UserId == userId);
                int totalPages = (int)Math.Ceiling(totalFavorites / (double)pageSize);

                // 生成分页链接（如果超过一页才显示分页）
                if (totalPages > 1)
                {
                    int currentPage = pageIndex;
                    // 限定显示 5 个页码（当前页前后各2个页码）
                    int startPage = currentPage - 2;
                    if (startPage < 1) startPage = 1;
                    int endPage = startPage + 4;
                    if (endPage > totalPages)
                    {
                        endPage = totalPages;
                        startPage = Math.Max(1, endPage - 4);
                    }
                    html.Append("<div class='pagination'>");

                    // 上一页链接
                    if (currentPage > 1)
                    {
                        html.AppendFormat("<a href='#' class='page-link' data-page='{0}'>上一页</a> ", currentPage - 1);
                    }

                    // 页码链接
                    for (int i = startPage; i <= endPage; i++)
                    {
                        if (i == currentPage)
                            html.AppendFormat("<span class='current-page'>{0}</span> ", i);
                        else
                            html.AppendFormat("<a href='#' class='page-link' data-page='{0}'>{0}</a> ", i);
                    }

                    // 下一页链接
                    if (currentPage < totalPages)
                    {
                        html.AppendFormat("<a href='#' class='page-link' data-page='{0}'>下一页</a> ", currentPage + 1);
                    }

                    html.Append("</div>");
                }

                return html.ToString();
            }
        }

        // 移除用户收藏的文章
        [WebMethod]
        public static string RemoveFavorite(int articleId)
        {
            int userId = Convert.ToInt32(HttpContext.Current.Session["UserId"]);

            using (var db = new ArticleDBEntities())
            {
                var userFavorite = db.UserFavorites
                                     .FirstOrDefault(uf => uf.UserId == userId && uf.ArticleId == articleId);

                if (userFavorite != null)
                {
                    db.UserFavorites.Remove(userFavorite);
                    db.SaveChanges();
                    return "Success";
                }
                else
                {
                    return "Fail";
                }
            }
        }
    }
}
