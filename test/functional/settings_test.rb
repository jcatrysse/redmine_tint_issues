# encoding: utf-8
require File.expand_path('../../../../../test/test_helper', __FILE__)

class TintIssuesSettingsTest < Redmine::ControllerTest
  tests SettingsController
  fixtures :users, :email_addresses, :roles

  def setup
    User.current = nil
    @request.session[:user_id] = 1
  end

  test "settings page shows every tint field, the picker images and the help icons" do
    get :plugin, :params => {:id => 'redmine_tint_issues'}
    assert_response :success
    %w(current old older veryold ancient).each { |a| assert_select "input[name=?]", "settings[#{a}_issue_age_color]" }
    %w(due_since moredue_since verydue_since).each { |a| assert_select "select[name=?]", "settings[#{a}_epoch]" }
    assert_select "input[name='settings[age_by_creation_date]'][type=radio]", 2
    assert_select 'a[onclick*="help_settings_age_by_creation_date"]'
    assert_select 'script', :text => /jscolor\.imageUrls = \{.*hs\.png/m
    assert_no_match(/redmine_tint_issues\.css/, response.body)
  end

  # The picker fills a required field with #FFFFFF: a white field in a dark theme, and a white tint after a save
  test "a color that is not set stays empty" do
    get :plugin, :params => {:id => 'redmine_tint_issues'}
    assert_response :success
    fields = css_select('input.color')
    assert_equal 10, fields.size
    assert_equal ['color {hash:true,required:false}'], fields.pluck('class').uniq
  end

  test "the fields are as wide as what they hold, and stand below their name on a phone" do
    get :plugin, :params => {:id => 'redmine_tint_issues'}
    assert_response :success
    assert_select 'table.tint-settings', 2
    assert_equal ['4'], css_select('table.tint-settings input[name$="_age]"], table.tint-settings input[name$="_since]"]').pluck('size').uniq
    assert_equal ['8'], css_select('input.color').pluck('size').uniq
    assert_match(/table\.tint-settings tr \{ display: flex/, css_select('head style').map(&:text).join)
  end

  test "rows with a light tint get dark text, rows with a dark tint only while hovered" do
    with_settings 'plugin_redmine_tint_issues' => {'current_issue_age_color' => '#fff3bf', 'old_issue_age_color' => '#203040'} do
      get :plugin, :params => {:id => 'redmine_tint_issues'}
    end
    assert_response :success
    css = css_select('head style').map(&:text).join
    hover = ':not(.context-menu-selection):hover { color-scheme:light; color:#212529; }'
    assert_includes css, "\ntable.list tbody tr.current:not(.context-menu-selection),\ntable.list tbody tr.current#{hover}\n"
    assert_includes css, "\ntable.list tbody tr.old#{hover}\n"
    assert_not_includes css, "\ntable.list tbody tr.old:not(.context-menu-selection),\n"
  end

  test "links take the text color wherever a tint sets it" do
    with_settings 'plugin_redmine_tint_issues' => {'current_issue_age_color' => '#fff3bf', 'old_issue_age_color' => '#203040'} do
      get :plugin, :params => {:id => 'redmine_tint_issues'}
    end
    assert_response :success
    css = css_select('head style').map(&:text).join
    hover = ':not(.context-menu-selection):hover a { color:inherit; }'
    assert_includes css, "\ntable.list tbody tr.current:not(.context-menu-selection) a,\ntable.list tbody tr.current#{hover}\n"
    assert_includes css, "\ntable.list tbody tr.old#{hover}\n"
    assert_not_includes css, "\ntable.list tbody tr.old:not(.context-menu-selection) a,\n"
  end

  test "rows are tinted only when the color is set" do
    with_settings 'plugin_redmine_tint_issues' => {'current_issue_age_color' => '', 'older_issue_age_color' => '#ffcc99'} do
      get :plugin, :params => {:id => 'redmine_tint_issues'}
    end
    assert_response :success
    css = css_select('head style').map(&:text).join
    assert_includes css, 'tr.older:nth-child(odd)           { background-color:#ffcc99; }'
    assert_equal %w(older), css.scan(/tbody tr\.(current|old|older|veryold|ancient)\b/).flatten.uniq
  end

  test "rows get a due border only when its color is set" do
    with_settings 'plugin_redmine_tint_issues' => {'overdue_color' => '#ff0000', 'due_since_color' => ''} do
      get :plugin, :params => {:id => 'redmine_tint_issues'}
    end
    assert_response :success
    css = css_select('head style').map(&:text).join
    assert_includes css, "border-left-color: #ff0000;"
    assert_equal 1, css.scan('border-left-style: solid').size
  end

  test "settings page needs an administrator" do
    @request.session[:user_id] = 2
    get :plugin, :params => {:id => 'redmine_tint_issues'}
    assert_response :forbidden
  end

  test "settings are saved" do
    post :plugin, :params => {:id => 'redmine_tint_issues', :settings => {
      :current_issue_age => '2', :current_issue_age_epoch => 'days', :current_issue_age_color => '#99ff99',
      :age_by_creation_date => '0'}}
    assert_redirected_to '/settings/plugin/redmine_tint_issues'
    settings = Setting['plugin_redmine_tint_issues']
    assert_equal '2', settings['current_issue_age']
    assert_equal '#99ff99', settings['current_issue_age_color']
    assert_equal '0', settings['age_by_creation_date']
  end
end
