using System;
using System.Collections.Generic;
using System.Runtime.Caching;
using System.Web;
using Newtonsoft.Json;

namespace ArticleSys
{
    public class CacheDataHandler : IHttpHandler
    {
        public bool IsReusable => false;

        public void ProcessRequest(HttpContext context)
        {
            context.Response.ContentType = "application/json; charset=utf-8";

            try
            {
                // 从 MemoryCache 拿出所有以 "chat_" 或 "image_" 前缀开头的项
                var allItems = MemoryCache.Default;

                var chatList = new List<object>();
                var imageList = new List<object>();

                foreach (var kvp in allItems)
                {
                    string key = kvp.Key;
                    string value = kvp.Value?.ToString();

                    if (key.StartsWith("chat_"))
                    {
                        chatList.Add(new { Key = key, Value = value });
                    }
                    else if (key.StartsWith("image_"))
                    {
                        imageList.Add(new { Key = key, Value = value });
                    }
                }

                // 返回 JSON：{ chatItems:[{Key,Value},...], imageItems:[...] }
                var result = new
                {
                    chatItems = chatList,
                    imageItems = imageList
                };

                context.Response.Write(JsonConvert.SerializeObject(result));
            }
            catch (Exception ex)
            {
                context.Response.StatusCode = 500;
                context.Response.Write(JsonConvert.SerializeObject(new { error = ex.Message }));
            }
        }
    }
}
