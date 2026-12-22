document.addEventListener("turbo:load", () => {
    const modal = document.getElementById("unbookmark-modal");
    const cancelButton = document.getElementById("cancel-unbookmark");
    const unbookmarkForm = document.getElementById("unbookmark-form");

    if (!modal || !cancelButton || !unbookmarkForm) return;

    document.querySelectorAll(".unbookmark-button").forEach((button) => {
        button.addEventListener("click", () => {
            const bookmarkId = button.dataset.bookmarkId;

            unbookmarkForm.action = `/bookmarks/${bookmarkId}`;
            modal.hidden = false;
        });
    });

    cancelButton.addEventListener("click", () => {
        modal.hidden = true;
    });
});

// =====================================
// 質問削除
// =====================================

document.addEventListener("turbo:load", () => {
    const deleteModal = document.getElementById("delete-modal");
    const cancelDeleteButton = document.getElementById("cancel-delete");
    const deleteForm = document.getElementById("delete-form");

    if (!deleteModal || !cancelDeleteButton || !deleteForm) return;

    document.querySelectorAll(".delete-button").forEach((button) => {
        button.addEventListener("click", () => {
            const questionId = button.dataset.questionId;

            // 削除する質問のURLを設定
            deleteForm.action = `/questions/${questionId}`;

            // 確認モーダルを表示
            deleteModal.hidden = false;
        });
    });

    // キャンセルボタン
    cancelDeleteButton.addEventListener("click", () => {
        deleteModal.hidden = true;
    });
});

document.addEventListener("DOMContentLoaded", () => {
    const logoutForm = document.querySelector("#logout-form");
    const logoutModal = document.querySelector("#logout-modal");
    const cancelLogout = document.querySelector("#cancel-logout");
    const confirmLogout = document.querySelector("#confirm-logout");

    if (!logoutForm || !logoutModal) return;

    logoutForm.addEventListener("submit", (event) => {
        event.preventDefault();
        logoutModal.hidden = false;
    });

    cancelLogout.addEventListener("click", () => {
        logoutModal.hidden = true;
    });

    confirmLogout.addEventListener("click", () => {
        logoutForm.submit();
    });
});