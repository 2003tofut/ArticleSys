using System;
using System.Linq;
using System.Web.Services;
using ArticleSys.Model;
using System.IO;

namespace ArticleSys
{
    public partial class EditArticle : System.Web.UI.Page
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
            return Session["UserId"] != null;
        }

        [WebMethod]
        public static object GetArticleData(string articleId)
        {
            using (var context = new ArticleDBEntities())
            {
                int id = int.Parse(articleId);
                var article = context.Articles.SingleOrDefault(a => a.Id == id);
                if (article != null)
                {
                    return new
                    {
                        title = article.Title,
                        content = article.Content,
                        categoryId = article.CategoryId,
                        coverImage = article.CoverImage  // 返回封面图片路径
                    };
                }
                return null;
            }
        }

        [WebMethod]
        public static object GetCategories()
        {
            using (var context = new ArticleDBEntities())
            {
                var categories = context.Categories
                    .Select(c => new { id = c.Id, name = c.CategoryName })
                    .ToList();
                return categories;
            }
        }

        [WebMethod]
        public static object UpdateArticle(string articleId, string title, string content, string categoryId, string coverImagePath)
        {
            using (var context = new ArticleDBEntities())
            {
                int id = int.Parse(articleId);
                var article = context.Articles.SingleOrDefault(a => a.Id == id);
                if (article != null)
                {
                    article.Title = title;
                    article.Content = content;
                    article.CategoryId = int.Parse(categoryId);

                    // 如果传入封面路径不为空，则更新封面图片
                    if (!string.IsNullOrEmpty(coverImagePath))
                    {
                        // 如果原来已经有封面图片，并且新封面与旧封面不同，则删除旧封面文件
                        if (!string.IsNullOrEmpty(article.CoverImage) && article.CoverImage != coverImagePath)
                        {
                            string oldImagePath = System.Web.HttpContext.Current.Server.MapPath(article.CoverImage);
                            if (System.IO.File.Exists(oldImagePath))
                            {
                                System.IO.File.Delete(oldImagePath);
                            }
                        }
                        article.CoverImage = coverImagePath;
                    }
                    context.SaveChanges();
                    string redirectUrl = "/ManageArticles.aspx";
                    return new { success = true, redirectUrl };
                }
                return new { success = false, errorMessage = "文章未找到" };
            }
        }
    }
}
