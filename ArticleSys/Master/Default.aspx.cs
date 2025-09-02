using System;
using System.Linq;
using System.Web.Services;
using ArticleSys.Model;
using System.Web.UI;
using System.Web;
using System.Text;

namespace ArticleSys.Master
{
    public partial class Default : Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // 禁止页面缓存
            Response.Cache.SetCacheability(HttpCacheability.NoCache);
            Response.Cache.SetNoStore();
            Response.Cache.SetExpires(DateTime.UtcNow.AddHours(-1));
            Response.Cache.SetRevalidation(HttpCacheRevalidation.AllCaches);

            // 自动登录检查
            if (!IsPostBack && Session["Username"] == null)
            {
                HttpCookie autoLoginCookie = Request.Cookies["AutoLogin"];
                if (autoLoginCookie != null)
                {
                    string username = autoLoginCookie["Username"];
                    string password = autoLoginCookie["Password"];

                    if (Login.ValidateLoginAuto(username, password))
                    {
                        // 登录成功，刷新页面
                        Response.Redirect(Request.Url.ToString());
                    }
                    else
                    {
                        // 清除无效Cookie
                        autoLoginCookie.Expires = DateTime.Now.AddDays(-1);
                        Response.Cookies.Add(autoLoginCookie);
                    }
                }
            }
        }
        // 加载热门文章
        [WebMethod]
        public static object LoadPopularArticles()
        {
            using (var context = new ArticleDBEntities())
            {
                var popularArticles = (from a in context.Articles
                                       join u in context.Users on a.UserId equals u.Id
                                       join c in context.Comments on a.Id equals c.ArticleId into articleComments
                                       from ac in articleComments.DefaultIfEmpty()
                                       group a by a.Id into g
                                       orderby g.Count() descending
                                       select new
                                       {
                                           Id = g.Key,
                                           g.FirstOrDefault().Title,
                                           CommentCount = g.Count()
                                       }).Take(8).ToList();

                return popularArticles;
            }
        }

        // 加载文章分类
        [WebMethod]
        public static object LoadCategories()
        {
            using (var context = new ArticleDBEntities())
            {
                var categories = context.Categories
                    .OrderBy(c => c.CategoryName)
                    .Select(c => new { c.Id, c.CategoryName })
                    .ToList();
                return categories;
            }
        }
        // 加载某个分类的文章
        [WebMethod]
        public static object LoadCategoryArticles(int categoryId)
        {
            using (var context = new ArticleDBEntities())
            {
                var categoryArticles = (from a in context.Articles
                                        join u in context.Users on a.UserId equals u.Id
                                        where a.CategoryId == categoryId
                                        orderby a.PublishDate descending
                                        select new
                                        {
                                            a.Id,
                                            a.Title,
                                            a.Content,
                                            a.PublishDate,
                                            u.Username
                                        }).ToList();

                var htmlBuilder = new StringBuilder();
                foreach (var article in categoryArticles)
                {
                    // 截取内容前 100 个字符
                    string truncatedContent = article.Content.Length > 100 ? article.Content.Substring(0, 100) + "..." : article.Content;

                    htmlBuilder.AppendLine("<div class='article-item'>");
                    htmlBuilder.AppendLine($"<h3><a href='/Master/ArticleDetails.aspx?ArticleId={article.Id}'>{article.Title}</a></h3>");
                    htmlBuilder.AppendLine($"<p>{truncatedContent}</p>");
                    htmlBuilder.AppendLine("</div>");
                }

                return htmlBuilder.ToString();
            }
        }
        [WebMethod]
        public static object LoadAllArticles()
        {
            using (var context = new ArticleDBEntities())
            {
                var articles = (from a in context.Articles
                                join u in context.Users on a.UserId equals u.Id
                                join c in context.Categories on a.CategoryId equals c.Id // 连接 Category 表
                                orderby a.PublishDate descending // 按发布时间降序排列
                                select new
                                {
                                    a.Id,
                                    a.Title,
                                    a.Content,
                                    a.PublishDate,
                                    u.Username,   // 获取作者
                                    c.CategoryName  // 获取分类名称
                                }).Take(5) // 只取前五篇文章
                                .ToList();

                var htmlBuilder = new StringBuilder();
                foreach (var article in articles)
                {
                    // 截取内容前 100 个字符
                    string truncatedContent = article.Content.Length > 100 ? article.Content.Substring(0, 100) + "..." : article.Content;

                    htmlBuilder.AppendLine("<div class='article-item'>");
                    htmlBuilder.AppendLine($"<h3><a href='/Master/ArticleDetails.aspx?ArticleId={article.Id}'>{article.Title}</a></h3>");
                    htmlBuilder.AppendLine($"<p>{truncatedContent}</p>");
                    htmlBuilder.AppendLine($"<p><strong>作者:</strong> {article.Username} | <strong>分类:</strong> {article.CategoryName}</p>");
                    htmlBuilder.AppendLine("</div>");
                }

                return htmlBuilder.ToString();
            }
        }

        [WebMethod(EnableSession = true)]
        public static object GetUserInfo()
        {
            // 改进的Cookie处理
            HttpCookie autoLoginCookie = HttpContext.Current.Request.Cookies["AutoLogin"];
            if (HttpContext.Current.Session["Username"] == null && autoLoginCookie != null)
            {
                string username = autoLoginCookie["Username"];
                string password = autoLoginCookie["Password"];
                Login.ValidateLoginAuto(username, password);
            }

            bool isLoggedIn = HttpContext.Current.Session["Username"] != null;
            string usernameSession = isLoggedIn ? HttpContext.Current.Session["Username"].ToString() : "";
            bool isAdmin = isLoggedIn && Convert.ToBoolean(HttpContext.Current.Session["IsAdmin"]);

            return new
            {
                IsLoggedIn = isLoggedIn,
                Username = usernameSession,
                IsAdmin = isAdmin
            };
        }

        [WebMethod]
        public static string Logout()
        {
            // 清除Session
            HttpContext.Current.Session.Clear();
            HttpContext.Current.Session.Abandon();

            // 清除自动登录Cookie
            HttpCookie autoLoginCookie = new HttpCookie("AutoLogin");
            autoLoginCookie.Expires = DateTime.Now.AddDays(-1);
            HttpContext.Current.Response.Cookies.Add(autoLoginCookie);

            return "success";
        }

    }
}
