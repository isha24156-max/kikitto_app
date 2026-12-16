
class AnswersController < ApplicationController
  before_action :set_answer, only: %i[show edit update destroy]

  # 編集・更新は投稿した本人のみ
  before_action :ensure_answer_owner!, only: %i[edit update]

  # 削除は教師または投稿した本人のみ
  before_action :ensure_delete_permission!, only: %i[destroy]

  # 回答一覧
  def index
    @answers = Answer.all
    @answer = Answer.new
  end

  # 回答詳細
  def show
  end

  # 回答投稿・回答一覧画面
  def new
    @answer = Answer.new

    if params[:question_id].present?
      @question = Question.find(params[:question_id])

      @answers = Answer.where(question_id: @question.id)
                       .order(created_at: :desc)
    else
      @question = nil
      @answers = Answer.none
    end

    # 戻り先を決定
    @back_path = case params[:from]
    when "student"
      classroom_questions_path(
        grade: params[:grade],
        classroom: params[:classroom],
        subject: params[:subject],
        q: params[:q],
        sort: params[:sort]
      )

    when "teacher"
      teacher_questions_path(
        grade: params[:grade],
        classroom: params[:classroom],
        subject: params[:subject],
        q: params[:q],
        sort: params[:sort],
        page: params[:page]
      )

    when "student_mypage"
      mypage_index_path(
        saved_page: params[:saved_page],
        my_page: params[:my_page],
        grade: params[:grade],
        classroom: params[:classroom],
        subject: params[:subject]
      )

    when "unanswered", "history", "all"
      teacher_mypage_index_path(
        view: params[:from],
        grade: params[:grade],
        classroom: params[:classroom],
        subject_id: params[:subject_id]
      )

    else
      root_path
    end
  end

  # 回答編集
  def edit
  end

  # 回答投稿
  def create
    @answer = Answer.new(answer_params)
    @answer.user_id = current_user.id

    if @answer.save
      redirect_to answer_list_path(@answer),
                  notice: "回答を投稿しました。",
                  status: :see_other
    else
      redirect_to answer_list_path(@answer),
                  alert: "回答を投稿できませんでした: #{@answer.errors.full_messages.join(', ')}",
                  status: :see_other
    end
  end

  # 回答更新
  def update
    if @answer.update(answer_params)
      redirect_to answer_list_path(@answer),
                  notice: "回答を更新しました。",
                  status: :see_other
    else
      redirect_to answer_list_path(@answer),
                  alert: "回答を更新できませんでした: #{@answer.errors.full_messages.join(', ')}",
                  status: :see_other
    end
  end

  # 回答削除
  def destroy
    question_id = @answer.question_id
    @answer.destroy!

    redirect_to new_answer_path(question_id: question_id),
                notice: "回答を削除しました。",
                status: :see_other
  end

  private

  # 回答取得
  def set_answer
    @answer = Answer.find(params[:id])
  end

  # 投稿者本人だけ編集・更新可能
  def ensure_answer_owner!
    return if current_user && @answer.user_id == current_user.id

    redirect_to root_path,
                alert: "自分が投稿した回答のみ編集できます。",
                status: :see_other
  end

  # 教師は全員、生徒は自分の回答のみ削除可能
  def ensure_delete_permission!
    return if current_user && (
      current_user.teacher? ||
      @answer.user_id == current_user.id
    )

    redirect_to root_path,
                alert: "この回答を削除する権限がありません。",
                status: :see_other
  end

  # 保存可能な項目
  def answer_params
    params.require(:answer).permit(
      :ans_content,
      :question_id,
      :image
    )
  end

  # 投稿・更新後に回答一覧へ戻る
  def answer_list_path(answer)
    new_answer_path(
      question_id: answer.question_id,
      from: params[:from],
      grade: params[:grade],
      classroom: params[:classroom],
      subject: params[:subject],
      subject_id: params[:subject_id],
      q: params[:q],
      sort: params[:sort],
      page: params[:page]
    )
  end
end
