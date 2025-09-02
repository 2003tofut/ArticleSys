using System;
using System.Linq;
using System.Web;
using System.Web.Services;
using System.Text;
using ArticleSys.Model;

namespace ArticleSys.Master
{
    public partial class ArticleDetails : System.Web.UI.Page
    {
        // 获取文章详情，包括封面图和附件路径
        [WebMethod]
        public static object GetArticleDetails(int articleId)
        {
            try
            {
                using (var db = new ArticleDBEntities())
                {
                    var article = db.Articles
                                    .Where(a => a.Id == articleId)
                                    .Select(a => new
                                    {
                                        Title = a.Title ?? "无标题",
                                        Content = a.Content ?? "无内容",
                                        a.PublishDate,
                                        Author = a.Users != null ? a.Users.Username : "未知作者",
                                        CoverImage = a.CoverImage,  // 文章封面图
                                        AttachmentPath = a.AttachmentPath // 附件路径
                                    })
                                    .FirstOrDefault();

                    if (article != null)
                    {
                        return new
                        {
                            title = article.Title,
                            content = article.Content,
                            publishDate = article.PublishDate?.ToString("yyyy-MM-dd HH:mm:ss") ?? "未知时间",
                            author = article.Author,
                            coverImage = article.CoverImage, // 返回封面图路径
                            attachmentPath = article.AttachmentPath
                        };
                    }

                    return new { error = "未找到文章" };
                }
            }
            catch
            {
                return new { error = "加载文章详情时发生错误，请稍后重试。" };
            }
        }

        // 获取评论
        [WebMethod]
        public static string GetComments(int articleId)
        {
            StringBuilder sb = new StringBuilder();
            try
            {
                using (var db = new ArticleDBEntities())
                {
                    var comments = db.Comments
                                     .Where(c => c.ArticleId == articleId)
                                     .OrderByDescending(c => c.CommentDate)
                                     .ToList();

                    if (comments.Any())
                    {
                        foreach (var comment in comments)
                        {
                            string commentDate = comment.CommentDate?.ToString("yyyy-MM-dd HH:mm:ss") ?? "未知时间";
                            sb.Append("<div class='comment-item'>");
                            sb.AppendFormat("<p>{0}</p>", comment.Content);
                            sb.AppendFormat("<small>评论者: {0} 于 {1}</small>",
                                comment.Users != null ? comment.Users.Username : "匿名用户",
                                commentDate);
                            sb.Append("</div><hr />");
                        }
                    }
                    else
                    {
                        sb.Append("<p>暂无评论</p>");
                    }
                }
            }
            catch
            {
                return "<p>评论加载失败，请稍后重试！</p>";
            }
            return sb.ToString();
        }

        // 提交评论
        [WebMethod]
        public static string SubmitComment(string content, int articleId)
        {
            try
            {
                if (HttpContext.Current.Session["UserId"] == null)
                {
                    return "RedirectToLogin";
                }

                int userId = Convert.ToInt32(HttpContext.Current.Session["UserId"]);

                using (var db = new ArticleDBEntities())
                {
                    var comment = new Comments
                    {
                        ArticleId = articleId,
                        UserId = userId,
                        Content = content,
                        CommentDate = DateTime.Now
                    };

                    db.Comments.Add(comment);
                    db.SaveChanges();
                }

                return "Success";
            }
            catch
            {
                return "Failed";
            }
        }

        // 切换收藏状态
        [WebMethod]
        public static string ToggleFavorite(int articleId)
        {
            try
            {
                if (HttpContext.Current.Session["UserId"] == null)
                {
                    return "RedirectToLogin";
                }

                int userId = Convert.ToInt32(HttpContext.Current.Session["UserId"]);

                using (var db = new ArticleDBEntities())
                {
                    var existingFavorite = db.UserFavorites
                                             .FirstOrDefault(f => f.UserId == userId && f.ArticleId == articleId);

                    if (existingFavorite != null) // 已收藏则取消收藏
                    {
                        db.UserFavorites.Remove(existingFavorite);
                        db.SaveChanges();
                        return "Removed";
                    }
                    else // 未收藏则添加收藏
                    {
                        var newFavorite = new UserFavorites
                        {
                            UserId = userId,
                            ArticleId = articleId,
                            CreatedAt = DateTime.Now
                        };

                        db.UserFavorites.Add(newFavorite);
                        db.SaveChanges();
                        return "Added";
                    }
                }
            }
            catch
            {
                return "Failed";
            }
        }

        // 检查用户是否已收藏该文章
        [WebMethod]
        public static string CheckFavoriteStatus(int articleId)
        {
            try
            {
                if (HttpContext.Current.Session["UserId"] == null)
                {
                    return "NotLoggedIn";
                }

                int userId = Convert.ToInt32(HttpContext.Current.Session["UserId"]);

                using (var db = new ArticleDBEntities())
                {
                    var existingFavorite = db.UserFavorites
                                             .FirstOrDefault(f => f.UserId == userId && f.ArticleId == articleId);

                    return existingFavorite != null ? "AlreadyFavorited" : "NotFavorited";
                }
            }
            catch
            {
                return "Error";
            }
        }
    }
}
