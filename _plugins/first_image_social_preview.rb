# Use the first image in a post as its social preview (og:image / twitter:image).
#
# jekyll-seo-tag reads `page.image`, which _config.yml defaults to the generic
# site preview. After a post's content is converted to HTML (and before the
# layout, where the seo tag runs), this finds the first <img> and uses it instead.
# If that image is a thumbnail wrapped in a link to a full-size image (as in
# photo-gallery.html), the full-size image is used.
#
# A post that sets `image:` in its own front matter keeps it.
module FirstImageSocialPreview
  IMG_TAG = /<img\b[^>]*>/i
  IMAGE_EXT = /\.(?:jpe?g|png|gif|webp)(?:[?#]|\z)/i

  def self.attr(tag, name)
    tag[/\b#{name}\s*=\s*"([^"]*)"/i, 1] || tag[/\b#{name}\s*=\s*'([^']*)'/i, 1]
  end

  # href of an <a> that is still open where the <img> starts, if it links to an image.
  def self.wrapping_image_link(html, img_pos)
    before = html[0...img_pos]
    a_start = before.rindex(/<a\b/i)
    return nil unless a_start
    return nil if before.index(%r{</a>}i, a_start)
    href = attr(before[a_start..][/\A<a\b[^>]*>/i].to_s, "href")
    href if href && href.match?(IMAGE_EXT)
  end

  def self.explicit_image?(doc)
    default = doc.site.frontmatter_defaults.find(doc.relative_path, doc.type, "image")
    doc.data["image"] && doc.data["image"] != default
  end

  Jekyll::Hooks.register :posts, :post_convert do |doc|
    next if explicit_image?(doc)

    html = doc.content.to_s
    match = IMG_TAG.match(html)
    next unless match

    tag = match[0]
    src = wrapping_image_link(html, match.begin(0)) || attr(tag, "src")
    next if src.nil? || src.strip.empty? || src.start_with?("data:")

    image = { "path" => src }
    alt = attr(tag, "alt")
    image["alt"] = alt unless alt.nil? || alt.strip.empty?
    doc.data["image"] = image
  end
end
