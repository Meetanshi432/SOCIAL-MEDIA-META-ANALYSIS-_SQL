USE ig_clone;

## =================================================== OBJECTIVE QUESTIONS ==================================================


-- --------------------------------------------------------------------------------------------------------------------------
## Q1. Are there any tables with duplicate or missing null values? If so, how would you handle them?
-- --------------------------------------------------------------------------------------------------------------------------

-- CHECKING NULL VALUES 
SELECT * FROM comments 
WHERE 1 IS NULL OR 2 IS NULL OR 3 IS NULL OR 4 IS NULL OR 5 IS NULL ;

SELECT * FROM follows 
WHERE 1 IS NULL OR 2 IS NULL OR 3 IS NULL;

SELECT * FROM likes 
WHERE 1 IS NULL OR 2 IS NULL OR 3 IS NULL;

SELECT * FROM photo_tags
WHERE 1 IS NULL OR 2 IS NULL;

SELECT * FROM photos
WHERE 1 IS NULL OR 2 IS NULL OR 3 IS NULL OR 4 IS NULL;

SELECT * FROM tags
WHERE 1 IS NULL OR 2 IS NULL OR 3 IS NULL;

SELECT * FROM users
WHERE 1 IS NULL OR 2 IS NULL OR 3 IS NULL;

-- CHECKING DUPLICATE VALUES
 SELECT * FROM comments
 GROUP BY 1,2,3,4,5 HAVING COUNT(*) > 1;
 
  SELECT * FROM follows
 GROUP BY 1,2,3 HAVING COUNT(*) > 1;
 
  SELECT * FROM likes
 GROUP BY 1,2,3 HAVING COUNT(*) > 1;
 
  SELECT * FROM photo_tags
 GROUP BY 1,2 HAVING COUNT(*) > 1;
 
  SELECT * FROM photos
 GROUP BY 1,2,3,4 HAVING COUNT(*) > 1;
 
   SELECT * FROM tags
 GROUP BY 1,2,3 HAVING COUNT(*) > 1;
 
   SELECT * FROM users
 GROUP BY 1,2,3 HAVING COUNT(*) > 1;

-- --------------------------------------------------------------------------------------------------------------------------
## Q2. What is the distribution of user activity levels (e.g., number of posts, likes, comments) across the user base?
-- --------------------------------------------------------------------------------------------------------------------------
SELECT u.id AS user_id, u.username,
       COUNT(DISTINCT p.id) AS num_posts,
       COUNT(DISTINCT l.photo_id) AS num_likes,
       COUNT(DISTINCT c.id) AS num_comments
FROM users u
LEFT JOIN photos p ON u.id = p.user_id
LEFT JOIN likes l ON u.id = l.user_id
LEFT JOIN comments c ON u.id = c.user_id
GROUP BY u.id, u.username;

-- --------------------------------------------------------------------------------------------------------------------------
## Q3. Calculate the average number of tags per post (photo_tags and photos tables).
-- --------------------------------------------------------------------------------------------------------------------------

SELECT AVG(tags) AS avg_tags_per_post
FROM (
	SELECT p.id,COUNT(t.tag_id) AS tags
	FROM photos p
	LEFT JOIN photo_tags t ON p.id = t.photo_id 
	GROUP BY p.id
    ) AS num_tags;
-- --------------------------------------------------------------------------------------------------------------------------
## Q4. Identify the top users with the highest engagement rates (likes, comments) on their posts and rank them.
-- --------------------------------------------------------------------------------------------------------------------------

select u.id, u.username,
	coalesce(l.total_likes,0) as total_likes,
	coalesce(c.total_comments,0) as total_comments,
	(coalesce(l.total_likes, 0) + coalesce(c.total_comments, 0)) as total_engagements,
	dense_rank() over(order by (coalesce(l.total_likes,0) + coalesce(c.total_comments,0)) desc, u.id ) as engagement_rankings
from users u 
left join ( select user_id,count(*) as total_likes from likes group by user_id) l on u.id=l.user_id
left join ( select user_id, count(*) as total_comments from comments group by user_id) c on u.id=c.user_id
order by engagement_rankings;

-- --------------------------------------------------------------------------------------------------------------------------
## Q5. Which users have the highest number of followers and followings?
-- --------------------------------------------------------------------------------------------------------------------------

-- HIGHEST NO. OF FOLLOWERS
SELECT id,username,followers_count
FROM (
		SELECT id
		,username
		,COUNT(follower_id) AS followers_count
		,DENSE_RANK() OVER(ORDER BY COUNT(follower_id) DESC) AS count_rank
		FROM users u 
		LEFT JOIN follows f ON u.id=f.followee_id 
		GROUP BY 1,2
) Z
WHERE count_rank=1
ORDER BY 1;

-- HIGHEST NO. OF FOLLOWINGS
SELECT id,username,followings_count
FROM (
		SELECT id
		,username
		,COUNT(followee_id) AS followings_count
		,DENSE_RANK() OVER(ORDER BY COUNT(followee_id) DESC) AS count_rank
		FROM users u 
		LEFT JOIN follows f ON u.id=f.follower_id 
		GROUP BY 1,2
) Z
WHERE count_rank=1
ORDER BY 1;
-- --------------------------------------------------------------------------------------------------------------------------
## Q6. Calculate the average engagement rate (likes, comments) per post for each user.
-- --------------------------------------------------------------------------------------------------------------------------

SELECT 
	u.id as user_id,
	u.username,
	COALESCE(p.num_posts, 0) AS num_posts,
	COALESCE(l.num_likes, 0) AS num_likes,
	COALESCE(c.num_comments, 0) AS num_comments,
	CASE 
		WHEN COALESCE(p.num_posts, 0) = 0 THEN 0
		ELSE (COALESCE(l.num_likes, 0) + COALESCE(c.num_comments, 0)) / COALESCE(p.num_posts, 0)
	END AS avg_engagement_rate
FROM users u
LEFT JOIN (SELECT user_id, COUNT(*) AS num_posts FROM photos
     GROUP BY user_id) p ON u.id = p.user_id
LEFT JOIN (SELECT user_id, COUNT(*) AS num_likes
     FROM likes
     GROUP BY user_id) l ON u.id = l.user_id
LEFT JOIN (SELECT user_id, COUNT(*) AS num_comments FROM comments GROUP BY user_id) c ON u.id = c.user_id
	ORDER BY avg_engagement_rate DESC;

-- --------------------------------------------------------------------------------------------------------------------------    
## Q7. Get the list of users who have never liked any post (users and likes tables)
-- --------------------------------------------------------------------------------------------------------------------------

SELECT id, username
FROM users 
WHERE id IN (
	SELECT id FROM users
	EXCEPT
	SELECT user_id FROM likes
    );

-- --------------------------------------------------------------------------------------------------------------------------    
## Q8. How can you leverage user-generated content (posts, hashtags, photo tags) to create more personalized and engaging ad 
-- campaigns?
-- --------------------------------------------------------------------------------------------------------------------------

-- Finding out tag_name for each photo liked by user
WITH tag_name AS(
SELECT l.user_id,tag_name,l.photo_id
FROM likes l
LEFT JOIN photo_tags pt ON  pt.photo_id=l.photo_id
LEFT JOIN tags t ON pt.tag_id=t.id
),

-- giving a tag_category to each tag_name to better understand the user liking
tag_category AS(
SELECT id tag_id,tag_name
, CASE WHEN tag_name IN ('happy', 'smile') THEN 'Joy-Emotions'
    WHEN tag_name IN ('stunning', 'dreamy') THEN 'Aesthetics'
    WHEN tag_name IN ('delicious', 'food', 'foodie') THEN 'Food'
    WHEN tag_name IN ('concert', 'party', 'drunk', 'lol','fun') THEN 'Party & Fun'
    WHEN tag_name IN ('beauty', 'hair') THEN 'Beauty'
    WHEN tag_name IN ('landscape', 'sunrise', 'sunset','beach') THEN 'Landscape'
    WHEN tag_name IN ('fashion', 'style') THEN 'Fashion'
    WHEN tag_name = 'photography' THEN 'Photography'
    ELSE NULL
END AS tag_category
FROM tags
),

-- counting the no. of likes a user did in each category and then ranking it 
likes_per_category AS (
SELECT user_id
,tag_category
,COUNT(photo_id) AS likes_done
,DENSE_RANK() OVER(PARTITION BY user_id ORDER BY COUNT(photo_id) DESC) AS likes_rank
FROM tag_name tn 
JOIN tag_category tc ON tn.tag_name=tc.tag_name
GROUP BY 1,2
ORDER BY 1,3 DESC
)

SELECT user_id,tag_category,likes_done
FROM likes_per_category a
WHERE likes_rank<=3;


-- --------------------------------------------------------------------------------------------------------------------------    
## Q9. Are there any correlations between user activity levels and specific content types (e.g., photos, videos, reels)? How 
--     can this information guide content creation and curation strategies?
-- --------------------------------------------------------------------------------------------------------------------------

-- User Upload Activity:
WITH uploads AS (
SELECT u.id user_id,
    u.username, 
    COUNT(p.id) AS photo_uploads
FROM users u
LEFT JOIN photos p ON u.id = p.user_id
GROUP BY 1,2
),

-- Likes per User's Photos:
likes AS (
SELECT u.id user_id
    , u.username 
    , COUNT(l.photo_id) AS total_likes
FROM users u
LEFT JOIN photos p ON u.id = p.user_id
LEFT JOIN likes l ON p.id = l.photo_id
GROUP BY 1,2
),

-- comments per User's Photos:
comments AS(
SELECT u.id user_id
    , u.username
    , COUNT(c.id) AS total_comments
FROM users u
LEFT JOIN photos p ON u.id = p.user_id
LEFT JOIN comments c ON p.id = c.photo_id
GROUP BY 1,2
)

-- CORRELATION BETWEEN NO. OF UPLOADS AND TOTAL_ENGAGAEMNET
	SELECT DISTINCT photo_uploads
	,ROUND(AVG(total_likes+total_comments) OVER(PARTITION BY photo_uploads),0) average_engagement
	FROM uploads u 
	JOIN likes l ON u.user_id=l.user_id
	JOIN comments c ON u.user_id=c.user_id;

-- --------------------------------------------------------------------------------------------------------------------------
## Q10. Calculate the total number of likes, comments, and photo tags for each user.
-- --------------------------------------------------------------------------------------------------------------------------

SELECT 
	u.id as id, 
    u.username,
	COALESCE(l.total_likes, 0) AS total_likes,
	COALESCE(c.total_comments, 0) AS total_comments,
	COALESCE(pt.total_photo_tags, 0) AS total_photo_tags
FROM users u
LEFT JOIN (
	SELECT 
		user_id, 
		COUNT(*) AS total_likes 
    FROM likes 
    GROUP BY user_id
) l ON u.id = l.user_id
LEFT JOIN (
	SELECT 
		user_id, 
        COUNT(*) AS total_comments 
        FROM comments 
        GROUP BY user_id
) c ON u.id = c.user_id
LEFT JOIN (
	SELECT 
		tag_id, 
        COUNT(*) AS total_photo_tags 
        FROM photo_tags 
        GROUP BY tag_id
) pt ON u.id = pt.tag_id;
	
-- --------------------------------------------------------------------------------------------------------------------------
## Q11. Rank users based on their total engagement (likes, comments, shares) over a month.
-- --------------------------------------------------------------------------------------------------------------------------

WITH engagement AS (
SELECT u.id AS user_id
,username
,MONTH(p.created_dat) `month`
,YEAR(p.created_dat) `year`
,p.id AS photo_id
,(COUNT(DISTINCT c.user_id)+ COUNT(DISTINCT l.user_id)) AS engagement_recieved
FROM users u 
LEFT JOIN photos p ON u.id=p.user_id
LEFT JOIN comments c ON c.photo_id=p.id
LEFT JOIN likes l ON l.photo_id=p.id
GROUP BY 1,2,3,4,5
)
SELECT user_id, username,`year`,`month`,SUM(engagement_recieved) AS total_engagement
,DENSE_RANK() OVER(PARTITION BY year, month ORDER BY SUM(engagement_recieved) DESC) AS engagement_rank
FROM engagement
where month is not null
GROUP BY 1,2,3,4;

-- --------------------------------------------------------------------------------------------------------------------------
## Q12. Retrieve the hashtags that have been used in posts with the highest average number of likes.
-- 		Use a CTE to calculate the average likes for each hashtag first.
-- --------------------------------------------------------------------------------------------------------------------------

WITH tag_name_and_likes AS (
SELECT t.id tag_id
,tag_name
,pt.photo_id 
,COUNT( DISTINCT l.user_id) total_likes
,AVG(COUNT( DISTINCT l.user_id)) OVER(PARTITION BY t.id) AS avg_likes
FROM tags t 
LEFT JOIN photo_tags pt ON t.id=pt.tag_id
JOIN likes l ON l.photo_id=pt.photo_id
GROUP BY 1,2,3
)

SELECT DISTINCT tag_id,tag_name
FROM tag_name_and_likes
WHERE avg_likes IN (SELECT MAX(avg_likes) FROM tag_name_and_likes )
ORDER BY 1;

-- --------------------------------------------------------------------------------------------------------------------------
## Q13. Retrieve the users who have started following someone after being followed by that person
-- --------------------------------------------------------------------------------------------------------------------------

SELECT 
	f1.follower_id, 
    f1.followee_id
FROM follows f1
JOIN follows f2 ON f1.follower_id = f2.followee_id AND f1.followee_id = f2.follower_id
WHERE f1.created_at > f2.created_at;
 

