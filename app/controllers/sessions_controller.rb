class SessionsController < ApplicationController
  def new
    if current_user
      redirect_to(
        current_user.teacher? ? teacher_questions_select_path : questions_path
      )
    end
  end

  def create
    email = params[:email]
    password = params[:password]

    # 1. 未入力チェック
    if email.blank? || password.blank?
      flash.now[:alert] = "メールアドレスとパスワードを入力してください"
      render :new, status: :unprocessable_entity
      return
    end

    # 2. ユーザー検索 & パスワード照合
    user = User.find_by(mail: email)
    if user && user.authenticate(password)
      session[:user_id] = user.id

      # 3. 役割（role）に応じた遷移先の分岐
      redirect_url = user.teacher? ? teacher_questions_select_path : questions_path

      redirect_to redirect_url, notice: "ログインしました"
    else
      # 4. 不一致エラー
      flash.now[:alert] = "メールアドレスまたはパスワードが正しくありません"
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    session[:user_id] = nil
    redirect_to login_path, notice: "ログアウトしました"
  end
end