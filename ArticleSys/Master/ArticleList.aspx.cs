using System;
using System.Linq;
using System.Text;
using System.Web.Script.Serialization;
using System.Web.Services;
using ArticleSys.Model;

namespace ArticleSys.Master
{
    public partial class ArticleList : System.Web.UI.Page
    {
        private const int PageSize = 4;

        protected void Page_Load(object sender, EventArgs e)
        {
        }

        [WebMethod]
        public static string LoadDefaultArticles(int currentPage)
        {
            StringBuilder htmlBuilder = new StringBuilder();
            int totalPages;

            using (var context = new ArticleDBEntities())
            {
                int totalArticles = context.Articles.Count();
                totalPages = (int)Math.Ceiling(totalArticles / (double)PageSize);

                // 处理请求页超出范围的情况
                currentPage = Math.Max(1, Math.Min(currentPage, totalPages));

                var articles = context.Articles
                    .OrderByDescending(a => a.PublishDate)
                    .Skip((currentPage - 1) * PageSize)
                    .Take(PageSize)
                    .Select(a => new
                    {
                        a.Id,
                        a.Title,
                        a.Content,
                        a.PublishDate,
                        a.Users.Username
                    })
                    .ToList();

                foreach (var article in articles)
                {
                    htmlBuilder.Append("<div class='article-item'>")
                        .Append($"<h4 class='article-title'><a href='ArticleDetails.aspx?ArticleId={article.Id}'>{article.Title}</a></h4>")
                        .Append($"<p>{(article.Content.Length > 100 ? article.Content.Substring(0, 100) + "..." : article.Content)}</p>")
                        .Append($"<p><small>发布于 {article.PublishDate:yyyy-MM-dd} by {article.Username}</small></p>")
                        .Append("</div><hr />");
                }
            }

            var serializer = new JavaScriptSerializer();
            return serializer.Serialize(new
            {
                html = htmlBuilder.ToString(),
                totalPages
            });
        }

        [WebMethod]
        public static string SearchArticles(string searchQuery)
        {
            StringBuilder htmlBuilder = new StringBuilder();
            int totalPages = 1;

            using (var context = new ArticleDBEntities())
            {
                var query = context.Articles
                    .Where(a => a.Title.Contains(searchQuery) || a.Content.Contains(searchQuery));

                int totalArticles = query.Count();
                totalPages = (int)Math.Ceiling(totalArticles / (double)PageSize);

                var articles = query
                    .OrderByDescending(a => a.PublishDate)
                    .Take(PageSize)
                    .Select(a => new
                    {
                        a.Id,
                        a.Title,
                        a.Content,
                        a.PublishDate,
                        a.Users.Username
                    })
                    .ToList();

                foreach (var article in articles)
                {
                    htmlBuilder.Append("<div class='article-item'>")
                        .Append($"<h4 class='article-title'><a href='ArticleDetails.aspx?ArticleId={article.Id}'>{article.Title}</a></h4>")
                        .Append($"<p>{(article.Content.Length > 100 ? article.Content.Substring(0, 100) + "..." : article.Content)}</p>")
                        .Append($"<p><small>发布于 {article.PublishDate:yyyy-MM-dd} by {article.Username}</small></p>")
                        .Append("</div><hr />");
                }
            }

            var serializer = new JavaScriptSerializer();
            return serializer.Serialize(new
            {
                html = htmlBuilder.ToString(),
                totalPages
            });
        }
    }
}