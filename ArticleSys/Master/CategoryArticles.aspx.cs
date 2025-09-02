using System;
using System.Linq;
using System.Web.Services;
using ArticleSys.Model;

namespace ArticleSys.Master
{
    public partial class CategoryArticles : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
        }

        [WebMethod]
        public static object GetCategories()
        {
            using (var context = new ArticleDBEntities())
            {
                return context.Categories
                    .Select(c => new { c.Id, c.CategoryName })
                    .ToList();
            }
        }

        [WebMethod]
        public static object GetArticlesByCategory(string categoryId, int pageNumber = 1)
        {
            try
            {
                const int pageSize = 4;
                if (!int.TryParse(categoryId, out int id))
                    return new { error = "无效分类ID" };

                using (var context = new ArticleDBEntities())
                {
                    var category = context.Categories.FirstOrDefault(c => c.Id == id);
                    if (category == null)
                        return new { error = "分类不存在" };

                    var totalArticles = context.Articles.Count(a => a.CategoryId == id);
                    var totalPages = (int)Math.Ceiling(totalArticles / (double)pageSize);
                    pageNumber = Math.Max(1, Math.Min(pageNumber, totalPages));

                    var articles = context.Articles
                        .Where(a => a.CategoryId == id)
                        .OrderByDescending(a => a.PublishDate)
                        .Skip((pageNumber - 1) * pageSize)
                        .Take(pageSize)
                        .Select(a => new
                        {
                            a.Id,
                            a.Title,
                            a.Content,
                            a.PublishDate,
                            Username = a.Users != null ? a.Users.Username : "匿名",
                            category.CategoryName
                        })
                        .ToList();

                    var articlesHtml = string.Join("", articles.Select(a => $@"
                        <div class='article-item'>
                            <h3><a href='/Master/ArticleDetails.aspx?ArticleId={a.Id}'>{a.Title}</a></h3>
                            <p>{(a.Content.Length > 100 ? a.Content.Substring(0, 100) + "..." : a.Content)}</p>
                            <small>作者：{a.Username} | 分类：{a.CategoryName} | 发布日期：{a.PublishDate:yyyy-MM-dd}</small>
                        </div>
                    "));

                    return new
                    {
                        articlesHtml,
                        categoryName = category.CategoryName,
                        currentPage = pageNumber,
                        totalPages,
                        hasPrevious = pageNumber > 1,
                        hasNext = pageNumber < totalPages
                    };
                }
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"服务器错误: {ex}");
                return new { error = "服务器处理请求时发生错误" };
            }
        }
    }
}