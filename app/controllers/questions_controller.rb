class QuestionsController < ApplicationController
  before_action :set_question, only: %i[show edit update destroy]
  before_action :load_classroom_selection, only: %i[new create classroom]

  # 全体質問一覧・検索
  def index
    @questions = Question.all

    if params[:q].present?
      keyword = ActiveRecord::Base.sanitize_sql_like(params[:q].strip)
      @questions = @questions.where("q_content LIKE ?", "%#{keyword}%")
    end

    @questions = @questions.order(created_at: :desc).page(params[:page]).per(15)
  end

  def show
  end

  # 質問の新規作成画面
  def new
    @question = Question.new
    if @grade_course_subject
      @question.grade_course_subject_id = @grade_course_subject.id
    end
  end

  def edit
  end

# 質問の新規作成
# 質問の新規作成
# 質問の新規作成


def create
  unless logged_in?
    redirect_to login_path, alert: "ログインしてください。"
    return
  end

  @question = Question.new(question_params)
  @question.deadline = Date.current
  @question.user_id = current_user.id

  if @grade_course_subject.present?
    @question.grade_course_subject_id = @grade_course_subject.id
  end

  uploaded_images = Array(params[:question_images]).compact_blank

  if uploaded_images.length > 5
    @question.errors.add(:base, "画像は5枚まで選択できます。")
    render :new, status: :unprocessable_entity
    return
  end

  unless valid_question_images?(uploaded_images)
    @question.errors.add(:base, "画像は画像ファイルで、1枚10MB以内にしてください。")
    render :new, status: :unprocessable_entity
    return
  end

  if @question.save
    image_upload_error = false

    uploaded_images.each_with_index do |uploaded_image, index|
      begin
        Cloudinary::Uploader.upload(
          uploaded_image.tempfile.path,
          public_id: question_image_public_id(@question.id, index + 1),
          overwrite: true,
          invalidate: true,
          resource_type: "image"
        )
      rescue StandardError => e
        Rails.logger.error "画像アップロード失敗: #{e.message}"
        image_upload_error = true
      end
    end

    ActionCable.server.broadcast(
      "questions_#{@question.grade_course_subject_id}",
      { question_id: @question.id }
    )

    if image_upload_error
      redirect_to classroom_questions_path(
        grade: @grade,
        classroom: @classroom,
        subject: @subject_number
      ), alert: "質問は投稿しましたが、一部の画像を保存できませんでした。"
    else
      redirect_to classroom_questions_path(
        grade: @grade,
        classroom: @classroom,
        subject: @subject_number
      ), notice: "質問を作成しました。"
    end
  else
    render :new, status: :unprocessable_entity
  end
end




def update
  uploaded_images = Array(params[:question_images]).compact_blank
  removed_images = Array(params[:remove_question_images]).map(&:to_i).select { |n| (1..5).include?(n) }.uniq

  if uploaded_images.length > 5
    @question.errors.add(:base, "画像は5枚まで選択できます。")
    render :edit, status: :unprocessable_entity
    return
  end

  unless valid_question_images?(uploaded_images)
    @question.errors.add(:base, "画像は画像ファイルで、1枚10MB以内にしてください。")
    render :edit, status: :unprocessable_entity
    return
  end

  # 現在Cloudinaryに保存されている画像番号を調べる
  existing_numbers = (1..5).select do |number|
    cloudinary_image_exists?(question_image_public_id(@question.id, number))
  end

  # 削除予定の画像を除いた枚数を確認
  remaining_numbers = existing_numbers - removed_images

  if remaining_numbers.length + uploaded_images.length > 5
    @question.errors.add(:base, "画像は合計5枚までにしてください。")
    render :edit, status: :unprocessable_entity
    return
  end

  respond_to do |format|
    if @question.update(question_params)
      @question.touch
      image_upload_error = false

      begin
        # 削除ボタンが押された画像を削除
        removed_images.each do |number|
          public_id = question_image_public_id(@question.id, number)

          Cloudinary::Uploader.destroy(
            public_id,
            invalidate: true,
            resource_type: "image"
          )
        end

        # 空いている番号に新しい画像を保存
        occupied_numbers = remaining_numbers.dup

        uploaded_images.each do |uploaded_image|
          free_number = (1..5).find do |number|
            !occupied_numbers.include?(number)
          end

          break unless free_number

          Cloudinary::Uploader.upload(
            uploaded_image.tempfile.path,
            public_id: question_image_public_id(@question.id, free_number),
            overwrite: true,
            invalidate: true,
            resource_type: "image"
          )

          occupied_numbers << free_number
        end

      rescue StandardError => e
        Rails.logger.error "画像更新失敗: #{e.message}"
        image_upload_error = true
      end

      grade_val = params[:grade].presence || @question.grade_course_subject&.grade&.g_number
      classroom_val = params[:classroom].presence || @question.grade_course_subject&.course&.c_number
      subject_val = params[:subject].presence || @question.grade_course_subject&.subject_id

      redirect_target =
        if grade_val.present? && classroom_val.present? && subject_val.present?
          classroom_questions_path(
            grade: grade_val,
            classroom: classroom_val,
            subject: subject_val,
            q: params[:q],
            sort: params[:sort],
            page: params[:page]
          )
        else
          @question
        end

      if image_upload_error
        format.html do
          redirect_to redirect_target,
                      alert: "質問は更新しましたが、一部の画像を更新できませんでした。",
                      status: :see_other
        end
        format.json do
          render json: { error: "画像を更新できませんでした。" },
                 status: :unprocessable_entity
        end
      else
        format.html do
          redirect_to redirect_target,
                      notice: "質問を更新しました。",
                      status: :see_other
        end
        format.json { render :show, status: :ok, location: @question }
      end

    else
      format.html { render :edit, status: :unprocessable_entity }
      format.json { render json: @question.errors, status: :unprocessable_entity }
    end
  end
end

  def destroy
    @question.destroy!

    redirect_path = if params[:from] == "mypage"
      mypage_index_path(
        grade: params[:grade],
        classroom: params[:classroom],
        subject: params[:subject]
      )
    else
      questions_path
    end

    respond_to do |format|
      format.html do
        redirect_to redirect_path,
                    notice: "質問を削除しました。",
                    status: :see_other
      end

      format.json { head :no_content }
    end
  end

# 専用クラスルーム質問一覧
# 専用クラスルーム質問一覧
def classroom
  if @grade.blank? || @classroom.blank? || @subject_number.blank?
    redirect_to questions_path,
                alert: "学年・クラス・教科をすべて選択してください。"
    return
  end

  # 選択された学年・クラス・教科の質問だけ取得
  if @grade_course_subject
    @questions = Question.where(
      grade_course_subject_id: @grade_course_subject.id
    )
  else
    @questions = Question.none
  end

  # 質問検索
  if params[:q].present?
    keyword = ActiveRecord::Base.sanitize_sql_like(
      params[:q].strip
    )

    @questions = @questions.where(
      "q_content LIKE ?",
      "%#{keyword}%"
    )
  end

  # 並び替え
  case params[:sort]
  when "oldest"
    @questions = @questions.order(created_at: :asc)

  when "unanswered"
    @questions = @questions.where.missing(:answers)
                           .order(created_at: :desc)

  when "answered"
    @questions = @questions.where.associated(:answers)
                           .distinct
                           .order(created_at: :desc)

  else
    @questions = @questions.order(created_at: :desc)
  end

  # ページネーション
  @questions = @questions.page(params[:page]).per(15)
end

  private

  def set_question
    @question = Question.find(params[:id])
  end

  def question_image_public_id(question_id, number)
    base = "kikitto_questions/questions/#{question_id}"

    number == 1 ? base : "#{base}_#{number}"
  end

  def valid_question_images?(images)
    images.all? do |image|
      image.content_type.to_s.start_with?("image/") &&
        image.size <= 10.megabytes
    end
  end

  def cloudinary_image_exists?(public_id)
    Cloudinary::Api.resource(public_id)
    true
  rescue Cloudinary::Api::NotFound
    false
  end

# パラメータから紐付けデータを判定する共通処理
# パラメータから紐付けデータを判定する共通処理
def load_classroom_selection
  @grade = params[:grade]
  @classroom = params[:classroom]
  @subject_number = params[:subject] || params[:subject_number]
  @subject = Subject.find_by(id: @subject_number)

  # 教科番号から教科名を取得
  @subject_record = Subject.find_by(id: @subject_number)

  return if @grade.blank? || @classroom.blank? || @subject_number.blank?

  grade_record = Grade.find_by(g_number: @grade)
  course_record = Course.find_by(c_number: @classroom)

  if grade_record && course_record
    # 紐付けレコードを検索
    @grade_course_subject = GradeCourseSubject.find_or_create_by(
      grade_id: grade_record.id,
      course_id: course_record.id,
      subject_id: @subject_number
    )
  end
end

def question_params
  params.require(:question).permit(
    :deadline,
    :q_content,
    :grade_course_subject_id
  )
end
end
